extends Node

signal level_loaded
signal level_started
signal run_completed(run_time: float)

const LEVEL_MUSIC := preload("res://assets/effects_sounds/suno_level_looped.ogg")

var current_level := ""
var session: RunSession
var progress := LevelProgress.new()
var saves := RunKeeper.new()

var _best_times := BestTimes.new()
var _players := PlayerHost.new()
var _music := AudioStreamPlayer.new()
var _pause_screen: CanvasLayer


func _ready() -> void:
	MenuKeys.register()
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameOptions.apply_smooth_motion(get_tree(), GameOptions.smooth_motion_enabled())
	add_child(_players)
	add_child(saves)
	_music.bus = &"Music"
	_music.stream = LEVEL_MUSIC
	add_child(_music)
	_pause_screen = SceneManager.get_pause_screen_instance()
	get_tree().root.add_child.call_deferred(_pause_screen)
	SceneChanger.scene_loaded.connect(_on_scene_loaded)
	SceneChanger.scene_load_failed.connect(_on_scene_load_failed)
	if DebugTools.enabled():
		add_child(DebugTools.new())


# counted in physics ticks, a Timer ran slow on a 60 Hz display
func _physics_process(delta: float) -> void:
	if is_clock_running():
		session.clock.time += delta
		saves.tick(delta)


func _input(event: InputEvent) -> void:
	var opens := event.is_action_pressed("ui_cancel") and not get_tree().paused and not DebugTools.enabled()
	if not (event.is_action_pressed("pause") or opens):
		return
	if is_loading() or not is_player_input_enabled() or not is_in_gameplay_level():
		return
	if get_tree().paused:
		resume_game()
	else:
		pause_game()


func start_full_run() -> void:
	start_session(RunSession.full_run())


func start_single_level(path: String) -> void:
	start_session(RunSession.single_level(path))


func start_session(new_session: RunSession) -> void:
	prepare_for_new_game()
	session = new_session
	saves.start(session)
	load_level(session.first_level())


func continue_run(run: SavedRun) -> void:
	prepare_for_new_game()
	session = run.session
	saves.resume(run)
	load_level(run.scene)


func prepare_for_new_game() -> void:
	session = null
	current_level = ""
	_players.place(PlayerHost.OFFSTAGE, false)
	if not _music.playing:
		_music.play()


func load_level(level_path: String) -> void:
	_change_scene(level_path)


## a level that shows up without load_level was started on its own, F6 in the editor
func enter_level(path: String) -> void:
	if not is_loading():
		prepare_for_new_game()
		enable_player_input()
	if session == null:
		session = RunSession.editor_run(path)
	current_level = path
	if session.unlocks_levels():
		progress.mark_reached(path)


func finish_level() -> void:
	if session.unlocks_levels():
		var unlocked := LevelCatalog.next_after(current_level)
		if unlocked != "":
			progress.mark_reached(unlocked)
	var next := session.next_level_after(current_level)
	if next != "":
		saves.advance(next)
		load_level(next)
		return
	saves.finish()
	if session.has_run_time():
		complete_game()
	else:
		go_to_main_menu()


func complete_game() -> void:
	if session.ranks_run_time():
		var run_time := get_current_run_time()
		var is_new_best := _best_times.offer_run(run_time)
		if is_new_best:
			run_completed.emit(run_time)
		GameAnalytics.track_game_completed(run_time, is_new_best)
		LeaderboardManager.submit_game_time.call_deferred(run_time)
	_change_scene(SceneManager.EndScreenPath)


func restart_game() -> void:
	_leave_pause()
	delete_player()
	start_session(session.restarted())


## the run stays saved
func go_to_main_menu() -> void:
	saves.leave()
	_leave_pause()
	_change_scene(SceneManager.StartScreenPath)


func quit_game() -> void:
	saves.leave()
	get_tree().quit()


func is_loading() -> bool:
	return SceneChanger.is_changing_scene()


func is_in_gameplay_level() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.is_in_group("gameplay_level")


func _change_scene(path: String) -> void:
	disable_player_input()
	SceneChanger.goto_scene(path)


func _on_scene_loaded() -> void:
	if not is_in_gameplay_level():
		_music.stop()
		# not before, the leaving level still asks for the player until the menu replaces it
		if get_tree().current_scene.scene_file_path == SceneManager.StartScreenPath:
			delete_player()
		return
	if not saves.is_resuming():
		session.clock.start_level()
	var level := get_tree().current_scene as LevelManager
	saves.enter(level)
	if not level.is_respawning():
		enable_player_input()
	level_loaded.emit()
	level_started.emit()


func _on_scene_load_failed(path: String) -> void:
	if path != SceneManager.StartScreenPath:
		go_to_main_menu()


func get_level_time() -> float:
	if current_level == "" or not is_in_gameplay_level():
		return 0.0
	return session.clock.level_time()


func is_clock_running() -> bool:
	if current_level == "" or get_tree().paused or is_loading() or LoadingScreen.is_shown():
		return false
	return is_in_gameplay_level()


## still the finished run's time on the end screen
func get_current_run_time() -> float:
	return session.clock.time if session != null else 0.0


func save_level_time() -> bool:
	var level_time := get_level_time()
	if not _best_times.offer_level(current_level, level_time):
		return false
	GameAnalytics.track_level_time(current_level, level_time, true)
	LeaderboardManager.submit_level_time.call_deferred(current_level, level_time)
	var total := total_time()
	if total.is_complete():
		LeaderboardManager.submit_total_time.call_deferred(total.time)
	return true


func get_best_time_for_level(level: String) -> float:
	return _best_times.level(level)


func get_best_run_time() -> float:
	return _best_times.run()


func total_time() -> TotalTime:
	return TotalTime.of_bests(get_best_time_for_level)


func get_all_level_times() -> Dictionary[String, float]:
	return _best_times.level_times()


func load_times() -> void:
	_best_times.reload()


func reset_best_times() -> void:
	_best_times.forget()


func pause_game() -> void:
	if get_tree().paused or not is_in_gameplay_level():
		return
	_players.without_camera_smoothing(func() -> void: get_tree().paused = true)
	saves.keep()
	_pause_screen.show_pause_screen()


func resume_game() -> void:
	if not get_tree().paused:
		return
	get_tree().paused = false
	_pause_screen.hide_pause_screen()


func _leave_pause() -> void:
	_pause_screen.hide_pause_screen(false)
	get_tree().paused = false


func show_loading_screen(show_progress: bool = true) -> void:
	disable_player_input()
	LoadingScreen.show_loading_screen(show_progress)


func hide_loading_screen() -> void:
	LoadingScreen.hide_loading_screen()
	if is_in_gameplay_level():
		enable_player_input()


func update_loading_progress(value: float) -> void:
	LoadingScreen.update_progress(value)


func get_player() -> Player:
	return _players.get_player()


func has_player() -> bool:
	return _players.has_player()


func delete_player() -> void:
	_players.discard()


func is_player_input_enabled() -> bool:
	return _players.controls_enabled()


func enable_player_input() -> void:
	_players.enable_controls()


func disable_player_input() -> void:
	_players.disable_controls()


func place_player_in_level(at: Vector2, shown: bool = true) -> void:
	_players.place(at, shown and is_in_gameplay_level())


func remove_player_from_level() -> void:
	_players.park()
