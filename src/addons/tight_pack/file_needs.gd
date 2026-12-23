@tool
extends RefCounted
## Which files of the project a file asks for, by what is written in it.

const TEXTS: Array[String] = ["gd", "gdshader", "gdshaderinc", "godot", "tres", "tscn"]
## files the game finds by the name of another one
const BESIDE: Array[String] = ["%s.sheet.res", "%s_guide.res"]

var _files: Dictionary[String, bool] = {}
var _in_folder: Dictionary[String, PackedStringArray] = {}
var _classes: Dictionary[String, String] = {}
var _known: Dictionary[String, PackedStringArray] = {}
var _path := RegEx.create_from_string("(?:res|uid)://[^\"'\\s]*")
var _number := RegEx.create_from_string("%[0-9.]*[a-z]")
var _name := RegEx.create_from_string("\\b[A-Z]\\w*")


func _init(files: Array[String]) -> void:
	for file in files:
		_files[file] = true
		var folder := file.get_base_dir()
		while folder.length() > "res://".length():
			_in_folder.get_or_add(folder, PackedStringArray()).append(file)
			folder = folder.get_base_dir()
	for one in ProjectSettings.get_global_class_list():
		_classes[one["class"]] = one["path"]


## all the files that must be there before one of these can be used
func closure(roots: PackedStringArray, closed: Dictionary[String, bool] = {}) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var ahead := roots.duplicate()
	while not ahead.is_empty():
		var file := ahead[-1]
		ahead.resize(ahead.size() - 1)
		if found.has(file):
			continue
		found[file] = true
		if not closed.has(file):
			ahead.append_array(of(file))
	return found


func of(file: String) -> PackedStringArray:
	if not _known.has(file):
		_known[file] = _read(file)
	return _known[file]


func _read(file: String) -> PackedStringArray:
	var needs := PackedStringArray()
	for stem: String in [file.get_basename(), file.get_base_dir().path_join(file.get_file().get_basename().to_lower())]:
		for beside in BESIDE:
			if _files.has(beside % stem):
				needs.append(beside % stem)
	if file.get_extension() in TEXTS:
		var text := FileAccess.get_file_as_string(file)
		for found in _path.search_all(text):
			needs.append_array(_meant_by(found.get_string()))
		if file.get_extension() == "gd":
			for found in _name.search_all(text):
				if _classes.has(found.get_string()):
					needs.append(_classes[found.get_string()])
	elif file.get_extension() == "res":
		for need in ResourceLoader.get_dependencies(file):
			for part in need.split("::", false):
				needs.append_array(_meant_by(part))
	return needs


func _meant_by(path: String) -> PackedStringArray:
	if path.begins_with("uid://"):
		var id := ResourceUID.text_to_id(path)
		path = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
	path = path.get_slice("::", 0) if path.count("::") == 1 else path
	if _files.has(path):
		return PackedStringArray([path])
	if "%" in path:
		var pattern := _number.sub(path, "*", true)
		var folder := path.get_slice("%", 0).get_base_dir()
		return PackedStringArray(Array(_in_folder.get(folder, PackedStringArray())).filter(func(file: String) -> bool: return file.match(pattern)))
	return _in_folder.get(path.trim_suffix("/"), PackedStringArray())
