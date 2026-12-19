extends Node

const SAVE_FILE: String = "user://talo_player.cfg"
const ENCRYPTION_KEY: String = "VeLiCeTaJnE_analytic$ h3sl0, n1k0mu h0 nerik3jte pls..."
const REPEAT_WINDOW_MSEC: int = 1000
const SIGN_IN_DELAY: float = 0.5
const PASSWORD_CHARS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()_+"

var _last_event: Dictionary = {}
var _last_event_msec: int = 0


func _ready() -> void:
	if not RunEnv.is_offline():
		get_tree().create_timer(SIGN_IN_DELAY).timeout.connect(_sign_in)


func _sign_in() -> void:
	var saved := _load_credentials()
	if saved.is_empty():
		await _register()
	else:
		await log_in(saved.identifier, saved.password)


## only a login talo rejects replaces the saved player, a failed request keeps it
func log_in(identifier: String, password: String) -> void:
	var result: PlayerAuthAPI.LoginResult = await Talo.player_auth.login(identifier, password)
	if result == PlayerAuthAPI.LoginResult.OK:
		_ensure_socket_connected()
	elif result == PlayerAuthAPI.LoginResult.FAILED and _credentials_rejected():
		await _register()
	else:
		push_error("Talo login failed, keeping the saved player")


func _credentials_rejected() -> bool:
	return Talo.player_auth.last_error.get_code() == TaloAuthError.ErrorCode.INVALID_CREDENTIALS


func _register() -> void:
	var identifier := "anon_" + str(Time.get_unix_time_from_system()) + "_" + str(randi() % 1000000)
	var password := _random_password(12)
	if await Talo.player_auth.register(identifier, password) != OK:
		push_error("Failed to register a Talo player: " + Talo.player_auth.last_error.get_string())
		return
	_save_credentials(identifier, password)
	_ensure_socket_connected()


# talo keeps the socket state private
func _ensure_socket_connected() -> void:
	if Talo.socket._socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		Talo.socket.open_connection()


func _random_password(length: int) -> String:
	var password := ""
	for _i in length:
		password += PASSWORD_CHARS[randi() % PASSWORD_CHARS.length()]
	return password


func _save_credentials(identifier: String, password: String) -> void:
	var config := ConfigFile.new()
	config.set_value("player", "identifier", identifier)
	config.set_value("player", "password", password)
	config.save_encrypted_pass(SAVE_FILE, ENCRYPTION_KEY)


func _load_credentials() -> Dictionary:
	var config := ConfigFile.new()
	if not FileAccess.file_exists(SAVE_FILE) or config.load_encrypted_pass(SAVE_FILE, ENCRYPTION_KEY) != OK:
		return {}
	return {
		"identifier": config.get_value("player", "identifier", ""),
		"password": config.get_value("player", "password", ""),
	}


func track_level_completed(level_name: String, time_seconds: float) -> void:
	_track("level_completed", {
		"level_name": level_name,
		"time_seconds": time_seconds
	})


func track_player_death(level_name: String, death_position: Vector2) -> void:
	_track("player_died", {
		"level_name": level_name,
		"position_x": death_position.x,
		"position_y": death_position.y,
		"time_in_level": GameManager.get_level_time()
	})


func track_level_time(level_name: String, time_seconds: float, is_new_best: bool) -> void:
	_track("level_best_time", {
		"level_name": level_name,
		"time_seconds": time_seconds,
		"is_new_best": is_new_best
	})


func track_game_completed(total_time_seconds: float, is_new_best: bool) -> void:
	_track("game_completed", {
		"total_time_seconds": total_time_seconds,
		"is_new_best": is_new_best
	})


func _track(event: String, props: Dictionary) -> void:
	if RunEnv.is_offline() or is_repeat(event, props, Time.get_ticks_msec()):
		return
	Talo.events.track(event, props)


## talo rejects an event equal to one sent less than a second ago
func is_repeat(event: String, props: Dictionary, now_msec: int) -> bool:
	var sent := {"name": event, "props": props}
	if sent == _last_event and now_msec - _last_event_msec < REPEAT_WINDOW_MSEC:
		return true
	_last_event = sent
	_last_event_msec = now_msec
	return false
