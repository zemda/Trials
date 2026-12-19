extends Node

signal level_loaded
signal level_started
signal game_paused
signal game_resumed
signal run_completed


const _config_path: String = "user://game_times.cfg"
var _config: ConfigFile = ConfigFile.new()
const _veri_secret: String = "VeLiCeTaJne h3sl0, n1k0mu h0 nerik3jte pls..."

var current_level: String = ""
var session: RunSession
var progress := LevelProgress.new()
var _is_loading: bool = false
var _is_paused: bool = false

var _total_game_time: float = 0.0
var _level_start_time: float = 0.0
var _timer_paused: bool = false

var _input_disabled: bool = false

var _pause_screen = null

var _player_instance = null
var _player_initialized: bool = false

var _music_player: AudioStreamPlayer
const LEVEL_MUSIC_PATH: String = "res://assets/effects_sounds/suno_level_looped.ogg"
var _is_music_initialized: bool = false


func _ready() -> void:
	load_times()
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameOptions.apply_smooth_motion(get_tree(), GameOptions.smooth_motion_enabled())
	_pause_screen = SceneManager.get_pause_screen_instance()
	get_tree().root.call_deferred("add_child", _pause_screen)
	
	SceneChanger.scene_loaded.connect(_on_scene_loaded)
	_initialize_music()
	if DebugTools.enabled():
		add_child(DebugTools.new())


# Counts physics ticks; a Timer ran at 60 % speed on a 60 Hz display.
func _physics_process(delta: float) -> void:
	if !_timer_paused and !_is_loading and current_level != "" and is_in_gameplay_level():
		_total_game_time += delta


func _input(event) -> void:
	if event.is_action_pressed("pause"): # TODO add also esc later
		if !_is_loading and !_input_disabled and is_in_gameplay_level():
			_toggle_pause()

func _initialize_music():
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	
	var music = load(LEVEL_MUSIC_PATH)
	if music:
		_music_player.stream = music
	else:
		printerr("Failed to load music: ", LEVEL_MUSIC_PATH)
		return
	
	add_child(_music_player)
	_is_music_initialized = true


func start_full_run() -> void:
	start_session(RunSession.full_run())


func start_single_level(path: String) -> void:
	start_session(RunSession.single_level(path))


func start_session(new_session: RunSession) -> void:
	prepare_for_new_game()
	session = new_session
	load_level(session.first_level())


func load_level(level_path: String) -> void:
	print("GameManager: Loading level: ", level_path)
	_is_loading = true
	
	SceneChanger.goto_scene(level_path)


## a level that shows up without load_level was started on its own, F6 in the editor
func enter_level(path: String) -> void:
	if not _is_loading:
		prepare_for_new_game()
		enable_player_input()
	if session == null:
		session = RunSession.editor_run(path)
	current_level = path
	if session.unlocks_levels():
		progress.mark_reached(path)


func finish_level() -> void:
	var next := session.next_level_after(current_level)
	if next != "":
		load_level(next)
	elif session.has_run_time():
		complete_game()
	else:
		go_to_main_menu()


func _on_scene_loaded() -> void:
	_is_loading = false
	if not is_in_gameplay_level():
		_stop_level_music()
		return

	load_times()
	_level_start_time = _total_game_time
	enable_player_input()
	_player_instance.visible = true
	_resume_timer()
	
	emit_signal("level_loaded")
	emit_signal("level_started")


func is_in_gameplay_level() -> bool:
	var current_scene = get_tree().current_scene
	if current_scene:
		return current_scene.is_in_group("gameplay_level")
	return false


func is_in_ui_screen() -> bool:
	var current_scene = get_tree().current_scene
	if current_scene:
		return current_scene.is_in_group("ui_screen")
	return false


func show_loading_screen(show_progress: bool = true) -> void:
	disable_player_input()
	_pause_timer()
	LoadingScreen.show_loading_screen(show_progress)


func hide_loading_screen() -> void:
	LoadingScreen.hide_loading_screen()
	_resume_timer()
	if is_in_gameplay_level():
		enable_player_input()


func update_loading_progress(progress: float) -> void:
	LoadingScreen.update_progress(progress)


func _pause_timer() -> void:
	if !_timer_paused:
		_timer_paused = true


func _resume_timer() -> void:
	if _timer_paused:
		_timer_paused = false


func get_level_time() -> float:
	if current_level == "" or !is_in_gameplay_level():
		return 0.0
	return _total_game_time - _level_start_time


func save_level_time() -> bool:
	var level_time = get_level_time()
	var best_level_time = get_best_time_for_level(current_level)
	
	if best_level_time == 0.0 or level_time < best_level_time:
		_config.set_value("level_times", current_level, level_time)
		save_times()
		
		GameAnalytics.track_level_time(current_level, level_time, true)
		call_deferred("_submit_level_time_to_leaderboard", current_level, level_time)
		return true
	return false


func get_best_time_for_level(level: String) -> float:
	if level == "":
		return 0.0
	return _config.get_value("level_times", level, 0.0)


func get_current_run_time() -> float:
	if !is_in_gameplay_level():
		return 0.0
	return _total_game_time


func get_best_run_time() -> float:
	return _config.get_value("run_times", "best_time", 0.0)


func save_run_time() -> bool:
	var run_time = _total_game_time
	var best_run_time = get_best_run_time()
	
	if best_run_time == 0.0 or run_time < best_run_time:
		_config.set_value("run_times", "best_time", run_time)
		save_times()
		emit_signal("run_completed", run_time)
		return true
	return false


func save_times() -> void:
	var error = _config.save_encrypted_pass(_config_path, _veri_secret)
	if error != OK:
		print("GameManager: Error saving times: ", error)


func load_times() -> void:
	if FileAccess.file_exists(_config_path):
		var error = _config.load_encrypted_pass(_config_path, _veri_secret)
		if error != OK:
			print("GameManager: Error loading times: ", error)
	else:
		_config.set_value("level_times", "initialized", true)
		_config.set_value("run_times", "initialized", true)
		save_times()


func complete_game() -> void:
	_pause_timer()
	if session.ranks_run_time():
		var is_new_best = save_run_time()
		GameAnalytics.track_game_completed(_total_game_time, is_new_best)
		call_deferred("_submit_game_time_to_leaderboard", _total_game_time)
	
	SceneChanger.goto_scene(SceneManager.EndScreenPath)


func _submit_level_time_to_leaderboard(level_path: String, time_seconds: float) -> void:
	await LeaderboardManager.submit_level_time(level_path, time_seconds)


func _submit_game_time_to_leaderboard(time_seconds: float) -> void:
	await LeaderboardManager.submit_game_time(time_seconds)


func _pause_game() -> void:
	if !_is_paused and is_in_gameplay_level():
		_pause_timer()
		_is_paused = true
		_stop_player_camera(func(): get_tree().paused = true)
		_show_pause_menu()
		emit_signal("game_paused")


func resume_game() -> void:
	if _is_paused:
		_is_paused = false
		get_tree().paused = false
		_hide_pause_menu()
		emit_signal("game_resumed")
		_resume_timer()


func _toggle_pause() -> void:
	if _is_paused:
		resume_game()
	else:
		_pause_game()


func _show_pause_menu() -> void:
	_pause_screen.show_pause_screen()


func _hide_pause_menu(animation: bool = true) -> void:
	_pause_screen.hide_pause_screen(animation)


func restart_game() -> void:
	_hide_pause_menu(false)
	if _is_paused:
		_is_paused = false
		get_tree().paused = false
	_delete_player()
	start_session(session.restarted())


func _delete_player() -> void:
	_player_instance.queue_free()
	_player_initialized = false


func prepare_for_new_game() -> void:
	session = null
	current_level = ""
	_total_game_time = 0.0
	_level_start_time = 0.0
	
	if not _player_initialized:
		initialize_player()
	
	_player_instance.global_position = Vector2(-2000, 0)
	_player_instance.visible = false
	_play_level_music()


func _play_level_music() -> void:
	if _is_music_initialized and !_music_player.playing:
		_music_player.play()


func _stop_level_music() -> void:
	if _is_music_initialized and _music_player.playing:
		_music_player.stop()


func disable_player_input() -> void:
	if _input_disabled or !_player_initialized:
		return
	_player_instance.velocity = Vector2.ZERO
	call_deferred("_deferred_player_input_helper", false)
	_player_instance.visible = false
	_input_disabled = true


func go_to_main_menu() -> void:
	if _is_paused:
		_is_paused = false
		get_tree().paused = false
	_delete_player()
	SceneChanger.goto_scene(SceneManager.StartScreenPath)


func _deferred_player_input_helper(enable: bool) -> void:
	if enable:
		_player_instance.process_mode = Node.PROCESS_MODE_INHERIT
		_player_instance.set_physics_process(true)
		_player_instance.set_process(true)
		_player_instance.set_process_input(true)
	else:
		_stop_player_camera(func(): _player_instance.process_mode = Node.PROCESS_MODE_DISABLED)
		_player_instance.set_physics_process(false)
		_player_instance.set_process(false)
		_player_instance.set_process_input(false)


# Stopping resets physics interpolation, and the camera's reset would smooth it one step further than the last tick.
func _stop_player_camera(stop: Callable) -> void:
	var camera: Camera2D = _player_instance.get_node_or_null("Camera2D") if is_instance_valid(_player_instance) else null
	if camera == null:
		stop.call()
		return
	var speed := camera.position_smoothing_speed
	camera.position_smoothing_speed = 0.0
	stop.call()
	camera.position_smoothing_speed = speed


func enable_player_input() -> void:
	if !_input_disabled or !_player_initialized:
		return
	call_deferred("_deferred_player_input_helper", true)
	
	_player_instance.visible = true
	_input_disabled = false


func initialize_player() -> void:
	_player_instance = SceneManager.get_player_instance()
	_player_instance.visible = false
	get_tree().root.call_deferred("add_child", _player_instance)
	
	_player_instance.global_position = Vector2(-2000, 0)
	
	_player_instance.set_physics_process(false)
	_player_instance.set_process_input(false)
	
	_player_initialized = true


func get_player() -> Player:
	if not _player_initialized:
		initialize_player()
	return _player_instance


func place_player_in_level(position: Vector2, pvisible: bool = true) -> void:
	_player_instance.teleport(position)
	_player_instance.visible = pvisible and is_in_gameplay_level()
	
	if is_in_gameplay_level() and !_input_disabled:
		_player_instance.set_physics_process(true)
		_player_instance.set_process_input(true)
	_player_instance.velocity = Vector2.ZERO
	_player_instance.is_dead = false


func remove_player_from_level() -> void:
	_player_instance.visible = false
	_player_instance.global_position = Vector2(-2000, 0)
	_player_instance.set_physics_process(false)
	_player_instance.set_process_input(false)


func reset_best_times() -> void:
	_config = ConfigFile.new()
	if FileAccess.file_exists(_config_path):
		var dir = DirAccess.open("user://")
		if dir:
			dir.remove(_config_path)
