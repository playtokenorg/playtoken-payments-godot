class_name PlayTokenClient
extends RefCounted

const BRIDGE := """globalThis.playTokenPaymentsCall ??= (site, game, method, input, answer) =>
	import(site + "/sdk.js")
		.then((sdk) => sdk.engineCall(game, method, input))
		.then(
			(result) => answer(JSON.stringify(result)),
			(error) => answer(JSON.stringify({ error: String(error.message || error) })),
		)"""

var _site := ""
var _game := ""


class Answer:
	extends RefCounted
	signal arrived(text: String)

	func receive(values: Array) -> void:
		arrived.emit(str(values[0]))


func _init(site: String, game: String) -> void:
	_site = site.trim_suffix("/")
	_game = game


func pay(url: String) -> Dictionary:
	var start := _site + "/pay?game=" + _game + "#"
	var order := url.trim_prefix(start)
	var pattern := RegEx.create_from_string("^0x[a-f0-9]{64}$")
	if not url.begins_with(start) or pattern.search(order) == null:
		return {"error": "Use the payment link that your game server created."}
	if OS.has_feature("web"):
		return await _call("pay", order)
	if OS.shell_open(url) != OK:
		return {"error": "Could not open the browser."}
	return {}


func connect_wallet() -> Dictionary:
	return await _call("connect")


func refresh() -> Dictionary:
	return await _call("state")


func disconnect_wallet() -> Dictionary:
	return await _call("disconnect")


func buy(item: String) -> Dictionary:
	return await _call("purchase", item)


func _call(method: String, input := "") -> Dictionary:
	if not OS.has_feature("web"):
		return {"error": "Buying without a game server works in web builds only."}
	JavaScriptBridge.eval(BRIDGE, true)
	var answer := Answer.new()
	var callback := JavaScriptBridge.create_callback(answer.receive)
	JavaScriptBridge.get_interface("globalThis").playTokenPaymentsCall(_site, _game, method, input, callback)
	var text: String = await answer.arrived
	return JSON.parse_string(text)
