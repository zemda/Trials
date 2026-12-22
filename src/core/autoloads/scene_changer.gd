extends Node

signal scene_loaded
signal scene_load_failed(path: String)

const MAX_LOAD_MSEC := 10000

var _loading_path := ""


func is_changing_scene() -> bool:
	return _loading_path != ""


func goto_scene(path: String) -> void:
	if is_changing_scene():
		push_warning("SceneChanger: %s asked for while %s loads" % [path, _loading_path])
		return
	_loading_path = path
	var level := LevelCatalog.find(path)
	LoadingScreen.show_loading_screen(true, level.title if level != null else "")
	var scene := await _load(path)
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
	if ResourceLoader.load_threaded_request(path) != OK:
		return null
	var started := Time.get_ticks_msec()
	var progress := []
	while Time.get_ticks_msec() - started < MAX_LOAD_MSEC:
		await get_tree().process_frame
		match ResourceLoader.load_threaded_get_status(path, progress):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				LoadingScreen.update_progress(progress[0])
			ResourceLoader.THREAD_LOAD_LOADED:
				return ResourceLoader.load_threaded_get(path) as PackedScene
			_:
				return null
	return null
