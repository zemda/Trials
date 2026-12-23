@tool
extends RefCounted
## What lies in an exported pack.

const MAGIC := 0x43504447
const VERSIONS: Array[int] = [3, 4]
const DIRECTORY_AT := 32

var _file: FileAccess
## path to where it begins and how long it is
var _places: Dictionary[String, Vector2i] = {}


func open(path: String) -> Error:
	_file = FileAccess.open(path, FileAccess.READ)
	if _file == null:
		return FileAccess.get_open_error()
	if _file.get_32() != MAGIC or _file.get_32() not in VERSIONS:
		return ERR_FILE_UNRECOGNIZED
	_file.seek(24)
	var base := _file.get_64()
	_file.seek(DIRECTORY_AT)
	_file.seek(_file.get_64())
	for i in _file.get_32():
		var name := _file.get_buffer(_file.get_32()).get_string_from_utf8()
		_places["res://" + name.trim_prefix("res://")] = Vector2i(base + _file.get_64(), _file.get_64())
		_file.seek(_file.get_position() + 16)
		if _file.get_32() != 0:
			return ERR_FILE_UNRECOGNIZED
	return OK


func paths() -> Array[String]:
	return _places.keys()


func has(path: String) -> bool:
	return _places.has(path)


func size_of(path: String) -> int:
	return _places[path].y


func bytes_of(path: String) -> PackedByteArray:
	_file.seek(_places[path].x)
	return _file.get_buffer(_places[path].y)
