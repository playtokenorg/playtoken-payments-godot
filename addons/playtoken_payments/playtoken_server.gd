class_name PlayTokenServer
extends Node

signal problem(message: String)

const Ed25519 := preload("ed25519.gd")
const PRIVATE_PREFIX := "302e020100300506032b657004220420"
const PUBLIC_PREFIX := "302a300506032b6570032100"

var _site := ""
var _game := ""
var _key := PackedByteArray()
var _verifier := PackedByteArray()
var _listening := false


static func generate_keys() -> Dictionary:
	var key := Crypto.new().generate_random_bytes(32)
	var private_key := Marshalls.raw_to_base64(PRIVATE_PREFIX.hex_decode() + key)
	return {
		"private_key": "-----BEGIN PRIVATE KEY-----\n" + private_key + "\n-----END PRIVATE KEY-----\n",
		"public_key": _to_base64(PUBLIC_PREFIX.hex_decode() + Ed25519.public_key(key)),
	}


func start(site: String, game: String, private_key: String, verification_key: String) -> String:
	if OS.has_feature("template") and not OS.has_feature("dedicated_server"):
		return "Use PlayTokenServer in a dedicated server export. Never ship your key to players."
	var fault := _choose(site, game)
	if not fault.is_empty():
		return fault
	var body := ""
	for line in private_key.split("\n"):
		if not line.begins_with("-----"):
			body += line.strip_edges()
	_key = _strip(PRIVATE_PREFIX, body)
	_verifier = _strip(PUBLIC_PREFIX, verification_key)
	if _key.is_empty() or _verifier.is_empty():
		return "Use the private key that generate_keys created and the verification key from Studio."
	return ""


func begin_connection(site: String, game: String, public_key: String) -> Dictionary:
	var fault := _choose(site, game)
	if not fault.is_empty():
		return {"error": fault}
	var reply := await _post("/v2/pairing", JSON.stringify({"game": game, "publicKey": public_key}))
	if not reply.has("error"):
		reply["url"] = _site + "/studio/connect?game=" + game + "#" + str(reply.code)
	return reply


func wait_for_approval(connection: Dictionary) -> Dictionary:
	while _now() < int(connection.expires):
		var body := JSON.stringify({"game": _game, "ticket": connection.ticket})
		var reply := await _post("/v2/pairing", body)
		if reply.has("error"):
			return reply
		if reply.status == "declined":
			return {"error": "Connection declined in Studio."}
		if reply.status == "approved":
			return {
				"verification_key": reply.verificationKey,
				"contract": reply.contract,
				"chain": int(reply.chain),
			}
		await get_tree().create_timer(1.5).timeout
	return {"error": "Connection expired. Start again."}


func create_checkout(reference: String, price: String, options := {}) -> Dictionary:
	var input := {"reference": reference, "price": price}
	for name: String in ["outcomes", "weights", "player"]:
		if options.has(name):
			input[name] = options[name]
	if input.has("player") and str(input.player).strip_edges().is_empty():
		return {"error": "Omit player for guest checkout or supply a linked player ID."}
	return await _call("create", input)


func get_checkout(reference: String) -> Dictionary:
	return await _call("get", {"reference": reference})


func get_settlement(reference: String) -> Dictionary:
	return await _call("statement", {"reference": reference})


func begin_link(player: String) -> Dictionary:
	return await _call("begin", {"player": player})


func complete_link(player: String, link: String) -> Dictionary:
	return await _call("complete", {"player": player, "link": link})


func listen(deliver: Callable) -> void:
	if _listening:
		return
	_listening = true
	var backoff := 0.5
	while _listening and is_inside_tree():
		var result := await deliver_next(deliver)
		if not result.has("error"):
			backoff = 0.5
			continue
		problem.emit(str(result.error))
		if not is_inside_tree():
			return
		await get_tree().create_timer(backoff).timeout
		backoff = minf(30.0, backoff * 2.0)


func stop() -> void:
	_listening = false


func deliver_next(deliver: Callable) -> Dictionary:
	var envelope := await _call("event", {})
	if envelope.is_empty() or envelope.has("error"):
		return envelope
	var delivery := await _work(
		verify.bind(str(envelope.body), str(envelope.timestamp), str(envelope.signature))
	)
	if delivery.has("error"):
		return delivery
	if await deliver.call(delivery) != true:
		return {"error": "Order " + str(delivery.reference) + " was not saved. It will arrive again."}
	var receipt := await _call("ack", {"eventId": delivery.id})
	return receipt if receipt.has("error") else delivery


func verify(body: String, timestamp: String, signature: String) -> Dictionary:
	if not timestamp.is_valid_int() or absi(_now() - timestamp.to_int()) > 90:
		return {"error": "Missing or expired delivery signature."}
	var signed := ("webhook-v2\n" + _game + "\n" + timestamp + "\n" + body).to_utf8_buffer()
	if not Ed25519.verify(_verifier, signed, _from_base64(signature)):
		return {"error": "Invalid delivery signature."}
	var data: Variant = JSON.parse_string(body)
	var order := RegEx.create_from_string("^0x[0-9a-f]{64}$")
	if (
		not data is Dictionary
		or data.get("game") != _game
		or data.get("eventId") != data.get("order")
		or order.search(str(data.get("order"))) == null
		or data.get("type") not in ["checkout.granted", "checkout.refunded"]
	):
		return {"error": "Unexpected PlayToken event."}
	return {
		"id": data.order,
		"order": data.order,
		"reference": data.reference,
		"granted": data.type == "checkout.granted",
		"outcome": data.get("outcome", ""),
		"player": data.get("player", ""),
		"buyer": data.buyer,
		"price": data.price,
		"paid_units": data.paid.units,
		"paid_coin": data.paid.address,
		"contract": data.contract,
		"chain": int(data.chain),
		"tx": data.tx,
	}


func _call(action: String, input: Dictionary) -> Dictionary:
	if _key.is_empty():
		return {"error": "Call start with your keys first."}
	var body := JSON.stringify(input)
	var timestamp := str(_now())
	var nonce := Crypto.new().generate_random_bytes(16).hex_encode()
	var message := "\n".join(["v2", _site, _game, action, timestamp, nonce, body])
	var signed := await _work(_sign.bind(message.to_utf8_buffer()))
	return await _post(
		"/v2/server/" + action + "?game=" + _game,
		body,
		[
			"playtoken-time: " + timestamp,
			"playtoken-nonce: " + nonce,
			"playtoken-signature: " + str(signed.signature),
		]
	)


func _sign(message: PackedByteArray) -> Dictionary:
	return {"signature": _to_base64(Ed25519.sign(_key, message))}


func _work(job: Callable) -> Dictionary:
	var box := {}
	var task := WorkerThreadPool.add_task(func() -> void: box["result"] = job.call())
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return box.result


func _post(path: String, body: String, headers: Array = []) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 30.0
	http.max_redirects = 0
	http.body_size_limit = 1 << 20
	add_child(http)
	var lines := PackedStringArray(["content-type: application/json"] + headers)
	if http.request(_site + path, lines, HTTPClient.METHOD_POST, body) != OK:
		http.queue_free()
		return {"error": "Could not reach PlayToken."}
	var reply: Array = await http.request_completed
	http.queue_free()
	var parser := JSON.new()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or parser.parse(reply[3].get_string_from_utf8()) != OK:
		return {"error": "PlayToken did not answer. Try again."}
	var data: Variant = parser.data
	if reply[1] < 200 or reply[1] > 299:
		var message: Variant = data.get("error") if data is Dictionary else null
		return {"error": message if message is String else "PlayToken request failed.", "status": reply[1]}
	return data if data is Dictionary else {}


func _choose(site: String, game: String) -> String:
	var secure := RegEx.create_from_string("^(https://[^/@?#]+|http://(localhost|127\\.0\\.0\\.1|\\[::1\\])(:[0-9]+)?)/?$")
	if secure.search(site) == null:
		return "Use HTTPS or a loopback address."
	if RegEx.create_from_string("^[a-f0-9]{16}$").search(game) == null:
		return "Invalid game ID."
	_site = site.trim_suffix("/")
	_game = game
	return ""


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


static func _to_base64(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


static func _from_base64(text: String) -> PackedByteArray:
	if RegEx.create_from_string("^[A-Za-z0-9_+/-]+={0,2}$").search(text) == null:
		return PackedByteArray()
	var plain := text.rstrip("=").replace("-", "+").replace("_", "/")
	return Marshalls.base64_to_raw(plain + "=".repeat((4 - plain.length() % 4) % 4))


static func _strip(prefix: String, text: String) -> PackedByteArray:
	var raw := _from_base64(text)
	var head := prefix.hex_decode()
	if raw.size() != head.size() + 32 or raw.slice(0, head.size()) != head:
		return PackedByteArray()
	return raw.slice(head.size())
