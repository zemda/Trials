class_name WorldPacks
extends Node
## brings the worlds the web build starts without, one after the other, each needs those before it

const LIST := "res://world_packs.json"

var _packs: Array[WorldPack] = []
var _scene_hashes: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web") or not FileAccess.file_exists(LIST):
		set_process(false)
		return
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	_scene_hashes = list.scenes
	for entry: Dictionary in list.packs:
		var pack := WorldPack.new(entry)
		_packs.append(pack)
		add_child(pack)
	_bring()


# not while he plays, he would feel it, and not while a thread loads, the engine looks for files without a lock
func _process(_delta: float) -> void:
	if GameManager.is_clock_running() or SceneChanger.is_thread_busy():
		return
	for pack in _packs:
		if pack.state == WorldPack.State.WHOLE:
			pack.mount()
			return
		if pack.state != WorldPack.State.THERE:
			return


func is_there(scene: String) -> bool:
	return _needed_for(scene).all(func(pack: WorldPack) -> bool: return pack.state == WorldPack.State.THERE)


func has_failed(scene: String) -> bool:
	return _needed_for(scene).any(func(pack: WorldPack) -> bool: return pack.state == WorldPack.State.FAILED)


## how much of all it waits for has come
func share(scene: String) -> float:
	var loaded := 0
	var bytes := 0
	for pack in _needed_for(scene):
		loaded += pack.loaded
		bytes += pack.bytes
	return float(loaded) / maxi(bytes, 1)


## from the list, or empty for a scene that is there from the start
func hash_of(scene: String) -> String:
	return _scene_hashes.get(scene, "")


func try_again() -> void:
	if not _packs.any(func(pack: WorldPack) -> bool: return pack.state == WorldPack.State.FAILED):
		return
	# the browser still runs an older game, whose packs may be gone from the server
	if JavaScriptBridge.pwa_needs_update():
		JavaScriptBridge.pwa_update()
	_bring()


func _bring() -> void:
	for pack in _packs:
		if pack.state in [WorldPack.State.AHEAD, WorldPack.State.FAILED]:
			await pack.bring()
		if pack.state == WorldPack.State.FAILED:
			return


func _needed_for(scene: String) -> Array[WorldPack]:
	var level := LevelCatalog.find(scene)
	if _packs.is_empty() or level == null or level.pack.is_empty():
		return []
	for i in _packs.size():
		if _packs[i].name == level.pack:
			return _packs.slice(0, i + 1)
	return []
