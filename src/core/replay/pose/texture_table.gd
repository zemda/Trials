class_name TextureTable
extends RefCounted

var paths: PackedStringArray = PackedStringArray()
var _ids: Dictionary = {}
var _loaded: Dictionary = {}


## 0 is "no texture", ids start at 1
func id_of(texture: Texture2D) -> int:
	if texture == null or texture.resource_path.is_empty():
		return 0
	var path := texture.resource_path
	if not _ids.has(path):
		paths.append(path)
		_ids[path] = paths.size()
	return _ids[path]


func texture(id: int) -> Texture2D:
	if id <= 0 or id > paths.size():
		return null
	if not _loaded.has(id):
		_loaded[id] = load(paths[id - 1]) as Texture2D
	return _loaded[id]


func set_paths(list: PackedStringArray) -> void:
	paths = list
	_ids.clear()
	_loaded.clear()
	for i in paths.size():
		_ids[paths[i]] = i + 1
