extends TrialsTest


class AuthServer extends TaloClient:
	var paths: Array[String] = []
	var error_code := ""

	func _init() -> void:
		super("/fake")

	func make_request(_method: HTTPClient.Method, url: String, _body: Dictionary = {}, _headers: Array[String] = [], _continuity: bool = false) -> Dictionary:
		paths.append(url)
		if error_code == "":
			return {status = 500, body = {}}
		return {status = 401, body = {errorCode = error_code}}


func _log_in_against(server: AuthServer) -> void:
	var auth := Talo.player_auth
	var real := auth.client
	auth.client = server
	await GameAnalytics.log_in("anon_saved", "secret")
	auth.client = real


func test_only_a_rejected_login_registers_a_new_player() -> void:
	var server := AuthServer.new()
	await _log_in_against(server)
	check(server.paths == ["/login"], "a login the server failed to answer went on to %s" % [server.paths])
	server.paths.clear()
	server.error_code = "INVALID_CREDENTIALS"
	await _log_in_against(server)
	check(server.paths == ["/login", "/register"], "rejected credentials went on to %s" % [server.paths])
	server.free()
