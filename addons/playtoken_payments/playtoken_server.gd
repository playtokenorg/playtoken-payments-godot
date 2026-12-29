class_name PlayTokenServer
extends Node

signal problem(message: String)

const SALE_EVENTS := ["checkout.granted", "checkout.refunded"]
const LATER_EVENTS := ["refund", "pass"]

var _site := ""
var _game := ""
var _secret := ""
var _listening := false
var _environment := "test"


func start(site: String, game: String, secret: String, environment := "test") -> String:
	if environment not in ["test", "simulation"]:
		return "Live payments are locked."
	if OS.has_feature("template") and not OS.has_feature("dedicated_server"):
		return "Use PlayTokenServer in a dedicated server export. Never ship your secret to players."
	var fault := _choose(site, game)
	if not fault.is_empty():
		return fault
	secret = secret.strip_edges()
	if RegEx.create_from_string("^playtoken_[a-f0-9]{64}$").search(secret) == null:
		return "Use the secret that your server received when you approved it in Studio."
	_environment = environment
	_secret = secret
	return ""


func begin_connection(site: String, game: String) -> Dictionary:
	var fault := _choose(site, game)
	if not fault.is_empty():
		return {"error": fault}
	var reply := await _post("/v2/pairing", JSON.stringify({"game": game}))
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
				"secret": reply.secret,
				"contract": reply.contract,
				"coin": reply.get("coin", ""),
				"chain": int(reply.chain),
			}
		await get_tree().create_timer(1.5).timeout
	return {"error": "Connection expired. Start again."}


func select_live(profile: Dictionary, current: Dictionary) -> Dictionary:
	return await _call("selectEditor", {
		"environment": "live",
		"chain": int(profile.get("chain", 0)),
		"contract": profile.get("contract", ""),
		"coin": profile.get("coin", ""),
		"editor": current.get("editor", ""),
		"revision": int(current.get("revision", 0)),
	})


func authorize_live(current: Dictionary) -> Dictionary:
	return await _call("authorizeLive", {
		"environment": "live",
		"editor": current.get("editor", ""),
		"revision": int(current.get("revision", 0)),
	})


func prepare_simulation() -> Dictionary:
	return await _call("prepareSimulation", {})


func select_simulation(profile: Dictionary, current: Dictionary) -> Dictionary:
	return await _call("selectEditor", {
		"environment": "simulation",
		"chain": int(profile.get("chain", 0)),
		"contract": profile.get("simulationContract", ""),
		"coin": profile.get("coin", ""),
		"editor": current.get("editor", ""),
		"revision": int(current.get("revision", 0)),
	})


func editor_status(editor := "") -> Dictionary:
	return await _call("editorStatus", {"environment": "test", "editor": editor})


func select_test(profile: Dictionary, current := {}) -> Dictionary:
	return await _call("selectEditor", {
		"environment": "test",
		"chain": int(profile.get("chain", 0)),
		"contract": profile.get("contract", ""),
		"coin": profile.get("coin", ""),
		"editor": current.get("editor", ""),
		"revision": int(current.get("revision", 0)),
	})


func create_checkout(reference: String, price: String, options := {}) -> Dictionary:
	var input := {"reference": reference, "price": price}
	for name: String in ["name", "player", "outcomes", "weights", "pass"]:
		if options.has(name):
			input[name] = options[name]
	if options.has("selection") or _environment == "simulation":
		var selection: Dictionary = options.get("selection", {})
		if selection.get("game") != _game or selection.get("environment") != _environment:
			return {"error": "Check the current editor selection and try again."}
		input.editor = selection.get("editor", "")
		input.environment = selection.get("environment", "")
		input.revision = int(selection.get("revision", 0))
		return await _call("editorCreate", input)
	return await _call("create", input)


func get_checkout(reference: String) -> Dictionary:
	return await _call("get", {"reference": reference})


func get_settlement(reference: String) -> Dictionary:
	return await _call("statement", {"reference": reference})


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
	var envelope := await _call("event", {"events": LATER_EVENTS})
	if envelope.is_empty() or envelope.has("error"):
		return envelope
	var delivery := verify(str(envelope.body), str(envelope.timestamp), str(envelope.signature))
	if delivery.has("error"):
		return delivery
	if await deliver.call(delivery) != true:
		return {"error": "Order " + str(delivery.reference) + " was not saved. It will arrive again."}
	var receipt := await _call("ack", {"eventId": delivery.id})
	return receipt if receipt.has("error") else delivery


func verify(body: String, timestamp: String, signature: String) -> Dictionary:
	if not timestamp.is_valid_int() or absi(_now() - timestamp.to_int()) > 90:
		return {"error": "Missing or expired delivery signature."}
	var expected := _sign(["webhook-v2", _game, timestamp, body]).to_utf8_buffer()
	if _secret.is_empty() or not Crypto.new().constant_time_compare(expected, signature.to_utf8_buffer()):
		return {"error": "Invalid delivery signature."}
	var data: Variant = JSON.parse_string(body)
	if not data is Dictionary:
		return {"error": "Unexpected PlayToken event."}
	var number := RegEx.create_from_string("^0x[0-9a-f]{64}$")
	var types := SALE_EVENTS if data.get("eventId") == data.get("order") else LATER_EVENTS
	if (
		data.get("game") != _game
		or data.get("environment", "test") != _environment
		or number.search(str(data.get("eventId"))) == null
		or number.search(str(data.get("order"))) == null
		or data.get("type") not in types
	):
		return {"error": "Unexpected PlayToken event."}
	var paid: Variant = data.get("paid")
	var coin: Dictionary = paid if paid is Dictionary else {}
	return {
		"game": data.game,
		"environment": _environment,
		"id": data.eventId,
		"type": data.type,
		"order": data.order,
		"reference": data.get("reference", ""),
		"granted": data.type == "checkout.granted",
		"outcome": data.get("outcome", ""),
		"buyer": data.get("buyer", ""),
		"price": data.get("price", ""),
		"paid_units": coin.get("units", ""),
		"paid_coin": coin.get("address", ""),
		"contract": data.get("contract", ""),
		"chain": int(data.get("chain", 0)),
		"tx": data.get("tx", ""),
		"refund_tx": data.get("refund", ""),
		"pass": data.get("pass", ""),
		"pass_paid": paid is bool and paid,
		"pass_until": int(data.get("until", 0)),
	}


func _call(action: String, input: Dictionary) -> Dictionary:
	if _environment == "simulation" and action in ["event", "ack", "get", "statement"]:
		input.environment = _environment
	if _secret.is_empty():
		return {"error": "Call start with your secret first."}
	var body := JSON.stringify(input)
	var timestamp := str(_now())
	var nonce := Crypto.new().generate_random_bytes(16).hex_encode()
	return await _post(
		"/v2/server/" + action + "?game=" + _game,
		body,
		[
			"playtoken-time: " + timestamp,
			"playtoken-nonce: " + nonce,
			"playtoken-signature: " + _sign(["v2", _site, _game, action, timestamp, nonce, body]),
		]
	)


func _sign(parts: Array) -> String:
	var message := "\n".join(PackedStringArray(parts)).to_utf8_buffer()
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _secret.to_utf8_buffer(), message).hex_encode()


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
