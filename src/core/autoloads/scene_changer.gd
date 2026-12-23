extends Node

signal scene_loaded
signal scene_load_failed(path: String)

const QUIT_WAIT_MSEC := 3000

var packs := WorldPacks.new()

var _loading_path := ""
var _is_quitting := false
# not a task of the worker pool, godot 4.8 locks up for good when one compiles a script that preloads a scene
var _loader := Thread.new()
var _loader_path := ""


func _ready() -> void:
	add_child(packs)


func is_changing_scene() -> bool:
	return _loading_path != ""


func load_ahead(path: String) -> void:
	# a build without threads says ok and starts nothing
	if not _is_quitting and packs.is_there(path) and _loader.start(ResourceLoader.load.bind(path)) == OK and _loader.is_started():
		_loader_path = path


func is_loading_ahead() -> bool:
	return _loader_path != "" and _loader.is_alive()


func is_thread_busy() -> bool:
	return _loader.is_alive()


## something smaller on the same thread, null when a scene change cuts in
func load_aside(job: Callable) -> Variant:
	while _loader.is_started() and not is_changing_scene():
		await get_tree().process_frame
	if is_changing_scene() or _is_quitting:
		return null
	if _loader.start(job) != OK or not _loader.is_started():
		return job.call()
	while _loader.is_alive():
		await get_tree().process_frame
		if is_changing_scene() or _is_quitting:
			return null
	return _join()


# quitting while the loader runs can leave the process running for good
func stop_loading() -> void:
	_is_quitting = true
	var deadline := Time.get_ticks_msec() + QUIT_WAIT_MSEC
	while _loader.is_alive() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if _loader.is_alive():
		push_warning("SceneChanger: quitting while %s still loads" % _loader_path)
	elif _loader.is_started():
		_join()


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
	if not packs.is_there(path) and not await _has_come(path, level.title):
		return null
	load_ahead(path)
	# a browser may refuse the thread
	if not _loader.is_started():
		return null if _is_quitting else load(path) as PackedScene
	return await _take_loaded()


## false when its world cannot be had
func _has_come(path: String, title: String) -> bool:
	packs.try_again()
	while not packs.is_there(path):
		if _is_quitting or packs.has_failed(path):
			return false
		if packs.share(path) < 1.0:
			LoadingScreen.show_arrival(packs.share(path), title)
		await get_tree().process_frame
	return true


func _take_loaded() -> PackedScene:
	LoadingScreen.show_loading_screen(false)
	var needs := ResourceLoader.get_dependencies(_loader_path) if _loader_path != "" else PackedStringArray()
	await get_tree().process_frame
	while _loader.is_alive():
		LoadingScreen.update_progress(_progress(needs))
		await get_tree().process_frame
	_loader_path = ""
	# stop_loading may have joined it already
	return _join() as PackedScene if _loader.is_started() else null


# a thread holds on to what it returned
func _join() -> Variant:
	var result: Variant = _loader.wait_to_finish()
	_loader = Thread.new()
	return result


func _progress(needs: PackedStringArray) -> float:
	var found := 0
	for need in needs:
		found += int(ResourceLoader.has_cached(need.get_slice("::", 0)))
	return found / maxf(needs.size(), 1.0)
