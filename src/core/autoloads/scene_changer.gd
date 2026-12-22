extends Node

signal scene_loaded
signal scene_load_failed(path: String)

const QUIT_WAIT_MSEC := 3000

var _loading_path := ""
var _is_quitting := false
# not a task of the worker pool, godot 4.8 locks up for good when one compiles a script that preloads a scene
var _loader := Thread.new()
var _loader_path := ""


func is_changing_scene() -> bool:
	return _loading_path != ""


func load_ahead(path: String) -> void:
	# a build without threads says ok and starts nothing
	if not _is_quitting and _loader.start(ResourceLoader.load.bind(path)) == OK and _loader.is_started():
		_loader_path = path


# quitting while the loader runs can leave the process running for good
func stop_loading() -> void:
	_is_quitting = true
	var deadline := Time.get_ticks_msec() + QUIT_WAIT_MSEC
	while _loader.is_alive() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if _loader.is_alive():
		push_warning("SceneChanger: quitting while %s still loads" % _loader_path)
	elif _loader.is_started():
		_loader.wait_to_finish()


func goto_scene(path: String) -> void:
	if is_changing_scene():
		push_warning("SceneChanger: %s asked for while %s loads" % [path, _loading_path])
		return
	_loading_path = path
	var scene := await _take_loaded() if path == _loader_path else await _load(path)
	if _is_quitting:
		return
	var next: Node = scene.instantiate() if scene != null else null
	if next == null:
		_finish()
		push_error("SceneChanger: cannot load " + path)
		scene_load_failed.emit(path)
		return
	# deferred so the leaving scene's coroutines on this process_frame still find the tree
	get_tree().change_scene_to_node.call_deferred(next)
	await get_tree().scene_changed
	# input comes on after one tick of the level, whatever the frame rate
	await get_tree().physics_frame
	_finish()
	scene_loaded.emit()


func _finish() -> void:
	LoadingScreen.hide_loading_screen()
	_loading_path = ""


func _load(path: String) -> PackedScene:
	var level := LevelCatalog.find(path)
	LoadingScreen.show_loading_screen(true, level.title if level != null else "")
	if _loader.is_started():
		await _take_loaded()
	load_ahead(path)
	# a browser may refuse the thread
	if not _loader.is_started():
		return null if _is_quitting else load(path) as PackedScene
	return await _take_loaded()


func _take_loaded() -> PackedScene:
	LoadingScreen.show_loading_screen(false)
	var needs := ResourceLoader.get_dependencies(_loader_path)
	await get_tree().process_frame
	while _loader.is_alive():
		LoadingScreen.update_progress(_progress(needs))
		await get_tree().process_frame
	_loader_path = ""
	# stop_loading may have joined it already
	return _loader.wait_to_finish() as PackedScene if _loader.is_started() else null


func _progress(needs: PackedStringArray) -> float:
	var found := 0
	for need in needs:
		found += int(ResourceLoader.has_cached(need.get_slice("::", 0)))
	return found / maxf(needs.size(), 1.0)
