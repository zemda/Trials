extends Node

signal level_loaded
## a level begins or the run goes on in it
signal level_started
signal run_completed(run_time: float)

## its first scene, whatever act is being played
var current_level := ""
var session: RunSession
var progress := LevelProgress.new()
var saves := RunKeeper.new()

var _results := RunResults.new()
var _players := PlayerHost.new()
var _music := LevelMusic.new()
var _pause_screen: CanvasLayer
var _is_new_level := false
var _is_level_over := false


func _init() -> void:
	add_child(_players)


func _ready() -> void:
	MenuKeys.register()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# a level listed after one that was finished opens too
	for level in _results.best.level_times():
		progress.mark_finished(level)
	GameOptions.apply_smooth_motion(get_tree(), GameOptions.smooth_motion_enabled())
	add_child(saves)
	add_child(_music)
	_pause_screen = SceneManager.get_pause_screen_instance()
	get_tree().root.add_child.call_deferred(_pause_screen)
	SceneChanger.scene_loaded.connect(_on_scene_loaded)
	SceneChanger.scene_load_failed.connect(_on_scene_load_failed)
	if DebugTools.enabled():
		add_child(DebugTools.new())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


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
	load_level(session.first_scene())


func continue_run(run: SavedRun) -> void:
	prepare_for_new_game()
	session = run.session
	saves.resume(run)
	load_level(run.scene)


func prepare_for_new_game() -> void:
	session = null
	current_level = ""
	_players.place(PlayerHost.OFFSTAGE, false)


func load_level(scene: String) -> void:
	if SceneChanger.packs.is_there(scene):
		_music.play_for(scene)
	_change_scene(scene)


## a level that shows up without load_level was started on its own, F6 in the editor
func enter_level(scene: String) -> void:
	if not is_loading():
		prepare_for_new_game()
		enable_player_input()
		_music.play_for(scene)
		_wait_for_player()
	if session == null:
		session = RunSession.editor_run(scene)
	var level := LevelCatalog.level_of(scene)
	_is_new_level = level != current_level
	current_level = level
	_is_level_over = session.has_finished(scene)
	if session.unlocks_levels():
		progress.mark_reached(level)
	if session.stays_in_level(scene):
		# once the level has its player, godot locks up for good when two threads load the same new scripts
		SceneChanger.load_ahead.call_deferred(session.next_scene(scene))


func _wait_for_player() -> void:
	if get_player().is_node_ready():
		return
	get_tree().paused = true
	await get_player().ready
	get_tree().paused = false


func finish_scene(scene: String) -> void:
	var next := session.next_scene(scene)
	if session.has_next_act(scene):
		session.carried = get_player().abilities.granted_flags()
	elif not session.has_finished(scene):
		_finish_level()
	elif not session.stays_in_level(scene) and session.unlocks_levels():
		progress.mark_epilogue_seen(current_level)
	if next != "":
		saves.advance(next)
		load_level(next)
		return
	saves.finish()
	if session.has_run_time():
		_change_scene(SceneManager.EndScreenPath)
	else:
		go_to_main_menu()


func _finish_level() -> void:
	var time := get_level_time()
	session.finish_level(current_level, get_best_time_for_level(current_level), get_best_run_time())
	if session.is_ranked():
		_results.add_level(current_level, time)
		saves.keep_ghost(current_level, time)
	if session.unlocks_levels():
		progress.mark_finished(current_level)
	if session.is_finished() and session.ranks_run_time() and _results.add_run(session.clock.time):
		run_completed.emit(session.clock.time)


func restart_game() -> void:
	_leave_pause()
	# not before, the leaving level still asks for the player until then
	get_tree().current_scene.tree_exited.connect(_players.renew, CONNECT_ONE_SHOT)
	start_session(session.restarted())


## the run stays saved
func go_to_main_menu() -> void:
	saves.leave()
	_leave_pause()
	# the level still ticks while the menu loads, nothing may strike him there
	if _players.has_player():
		_players.get_player().set_untouchable(true)
	_change_scene(SceneManager.StartScreenPath)


## the only way out, the window's close button included
func quit_game() -> void:
	saves.leave()
	await SceneChanger.stop_loading()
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
	var level := get_tree().current_scene as LevelManager
	_music.play_for(level.scene_file_path)
	saves.enter(level)
	if not level.is_respawning():
		enable_player_input()
	level_loaded.emit()
	if _is_new_level:
		level_started.emit()


func _on_scene_load_failed(path: String) -> void:
	if path != SceneManager.StartScreenPath:
		go_to_main_menu()


func get_level_time() -> float:
	if current_level == "" or not is_in_gameplay_level():
		return 0.0
	return session.clock.level_time()


func is_clock_running() -> bool:
	if current_level == "" or _is_level_over or get_tree().paused or is_loading() or LoadingScreen.is_shown():
		return false
	return is_in_gameplay_level()


## still the finished run's time on the end screen
func get_current_run_time() -> float:
	return session.clock.time if session != null else 0.0


func get_best_time_for_level(level: String) -> float:
	return _results.best.level(level)


func get_best_run_time() -> float:
	return _results.best.run()


func total_time() -> TotalTime:
	return _results.total()


func get_all_level_times() -> Dictionary[String, float]:
	return _results.best.level_times()


func load_times() -> void:
	_results.best.reload()


func reset_best_times() -> void:
	_results.best.forget()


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
