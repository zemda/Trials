extends Node

signal scene_loaded
signal scene_load_failed(path: String)

var _loading_path := ""
# not a task of the worker pool, godot 4.8 locks up for good when one compiles a script that preloads a scene
var _loader := Thread.new()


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
	# a browser may refuse the thread
	if _loader.start(ResourceLoader.load.bind(path)) != OK:
		return load(path) as PackedScene
	var needs := ResourceLoader.get_dependencies(path)
	await get_tree().process_frame
	while _loader.is_alive():
		LoadingScreen.update_progress(_progress(needs))
		await get_tree().process_frame
	return _loader.wait_to_finish() as PackedScene


func _progress(needs: PackedStringArray) -> float:
	var found := 0
	for need in needs:
		found += int(ResourceLoader.has_cached(need.get_slice("::", 0)))
	return found / maxf(needs.size(), 1.0)
