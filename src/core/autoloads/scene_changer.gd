extends Node

signal scene_loaded
signal scene_load_failed(path: String)

const QUIT_WAIT_MSEC := 3000
## of the bar, the rest is for the shaders drawn after the load
const LOAD_PART := 0.5

var packs := WorldPacks.new()

var _loading_path := ""
var _is_quitting := false
# not a WorkerThreadPool task, godot 4.8 locks up when one compiles a script preloading a scene
var _loader := Thread.new()
var _loader_path := ""
var _look: FirstLook
var _looked := {}


func _ready() -> void:
	add_child(packs)


func is_changing_scene() -> bool:
	return _loading_path != ""


func load_ahead(path: String) -> void:
	# a build without threads says ok and starts nothing
	if (not _is_quitting and packs.is_there(path)
			and _loader.start(_load_act.bind(path, get_tree().root.get_oversampling())) == OK and _loader.is_started()):
		_loader_path = path


func _load_act(path: String, oversampling: float) -> PackedScene:
	_drop_look()
	var scene := ResourceLoader.load(path) as PackedScene
	# without depth most drawings are never shown
	if scene != null and GameOptions.depth_quality() != DepthQuality.OFF:
		Sheet.shrink_all(scene, true)
	if scene != null and FirstLook.is_needed():
		_look = FirstLook.of([load(SceneManager.PlayerPath), scene, load(SceneManager.LoadingScreenPath)], oversampling)
	return scene


func _drop_look() -> void:
	if _look != null:
		_look.free()
		_look = null


func _exit_tree() -> void:
	_drop_look()


func is_loading_ahead() -> bool:
	return _loader_path != "" and _loader.is_alive()


func is_thread_busy() -> bool:
	return _loader.is_alive()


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


# quitting while the loader runs crashes, or leaves the process running for good
func stop_loading(wait_msec := QUIT_WAIT_MSEC) -> void:
	_is_quitting = true
	var deadline := Time.get_ticks_msec() + wait_msec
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
	if _look != null and not _is_quitting:
		await _draw_look(path)
	if _is_quitting:
		return
	var next: Node = scene.instantiate() if scene != null else null
	if next == null:
		_finish()
		push_error("SceneChanger: cannot load " + path)
		scene_load_failed.emit(path)
		return
	# deferred, the leaving scene's process_frame coroutines still need the tree
	get_tree().change_scene_to_node.call_deferred(next)
	await get_tree().scene_changed
	# input comes on after one tick of the level, whatever the frame rate
	await get_tree().physics_frame
	_finish()
	scene_loaded.emit()


func _draw_look(path: String) -> void:
	var level := LevelCatalog.find(path)
	var look := _look
	_look = null
	add_child(look)
	var from := LoadingScreen.told()
	var title := level.title if level != null else ""
	await look.draw_all(func(share: float) -> void: LoadingScreen.show_arrival(lerpf(from, 1.0, share), title))
	_looked[path] = true
	look.queue_free()


func _finish() -> void:
	LoadingScreen.update_progress(1.0)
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
		return null if _is_quitting else _load_act(path, get_tree().root.get_oversampling())
	return await _take_loaded()


func _has_come(path: String, title: String) -> bool:
	packs.try_again()
	while not packs.is_there(path):
		if _is_quitting or packs.has_failed(path):
			return false
		if packs.share(path) < 1.0:
			LoadingScreen.show_arrival(packs.share(path) * LOAD_PART, title)
		await get_tree().process_frame
	return true


func _take_loaded() -> PackedScene:
	LoadingScreen.show_loading_screen(false)
	var needs := ResourceLoader.get_dependencies(_loader_path) if _loader_path != "" else PackedStringArray()
	var is_all := _loader_path in _looked or not FirstLook.is_needed()
	var from := LoadingScreen.told()
	var to := maxf(from, 1.0 if is_all else LOAD_PART)
	await get_tree().process_frame
	while _loader.is_alive():
		LoadingScreen.update_progress(lerpf(from, to, _progress(needs)))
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
