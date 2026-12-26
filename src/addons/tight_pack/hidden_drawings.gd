@tool
extends EditorExportPlugin
## A lossy drawing with a sheet is never seen, the game only asks how large it is.

const FOLDER := "res://.godot/exported/"
const LOSSY := 1

var _shown: Dictionary[String, bool] = {}


func _get_name() -> String:
	return "HiddenDrawings"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_shown.clear()
	_find_shown("res://")


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if path.get_extension() not in ["svg", "png"] or _shown.has(path):
		return
	var sheet := path.get_basename() + Sheet.SUFFIX
	if not FileAccess.file_exists(sheet) or not _is_lossy(path):
		return
	var size := (load(path) as Texture2D).get_size()
	# else the game keeps the drawing in full colour
	if not _fits(load(sheet), path, Vector2i(size)):
		push_warning("HiddenDrawings: %s goes in whole, its sheet does not fit" % path)
		return
	var stand_in := PlaceholderTexture2D.new()
	stand_in.size = size
	var file := FOLDER + "hidden-%s-%s.res" % [path.md5_text(), path.get_file().get_basename()]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if ResourceSaver.save(stand_in, file, ResourceSaver.FLAG_COMPRESS) == OK:
		add_file(file, FileAccess.get_file_as_bytes(file), true)
		DirAccess.remove_absolute(file)


func _find_shown(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "tscn":
			_note_shown(load(folder.path_join(file)) as PackedScene)
		# a resource may show its drawing as it is, like a background layer
		elif file.get_extension() == "tres":
			for need in ResourceLoader.get_dependencies(folder.path_join(file)):
				_shown[need.get_slice("::", need.get_slice_count("::") - 1)] = true
	for below in DirAccess.get_directories_at(folder):
		if not below.begins_with("."):
			_find_shown(folder.path_join(below))


func _note_shown(scene: PackedScene) -> void:
	if scene == null:
		return
	var state := scene.get_state()
	for node in state.get_node_count():
		for property in state.get_node_property_count(node):
			var value: Variant = state.get_node_property_value(node, property)
			if value is Texture2D and Sheet.is_shown_whole(state, node, property):
				_shown[(value as Texture2D).resource_path] = true


func _is_lossy(path: String) -> bool:
	var settings := ConfigFile.new()
	return settings.load(path + ".import") == OK and settings.get_value("params", "compress/mode", 0) == LOSSY


# the editor has no instance of Sheet, only what it stores
func _fits(sheet: Resource, path: String, size: Vector2i) -> bool:
	var names := Image.new()
	return (sheet != null and sheet.get(&"source") == FileAccess.get_md5(path)
			and names.load_webp_from_buffer(sheet.get(&"texels")) == OK and names.get_size() == size)
