class_name NameTable
extends RefCounted

var names := PackedStringArray()

var _numbers: Dictionary[String, int] = {}
var _textures: Dictionary[int, Texture2D] = {}


func number_of(name: String) -> int:
	if name.is_empty():
		return 0
	if not _numbers.has(name):
		names.append(name)
		_numbers[name] = names.size()
	return _numbers[name]


func name_of(number: int) -> String:
	return names[number - 1] if number > 0 else ""


func texture(number: int) -> Texture2D:
	if number > 0 and not _textures.has(number):
		_textures[number] = load(name_of(number))
	return _textures.get(number)
