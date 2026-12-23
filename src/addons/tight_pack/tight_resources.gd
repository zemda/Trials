@tool
extends EditorExportPlugin
## Does what the export does with text scenes and resources, but compressed, which makes them a quarter of the size.

const FOLDER := "res://.godot/exported/"
const BINARY: Dictionary[String, String] = {"tscn": "scn", "tres": "res"}


func _get_name() -> String:
	return "TightResources"


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if not BINARY.has(path.get_extension()):
		return
	var resource := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if resource is PackedScene:
		resource = _repacked(resource as PackedScene)
	if resource == null:
		return
	var file := FOLDER + "tight-%s-%s.%s" % [path.md5_text(), path.get_file().get_basename(), BINARY[path.get_extension()]]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if ResourceSaver.save(resource, file, ResourceSaver.FLAG_COMPRESS) == OK:
		add_file(file, FileAccess.get_file_as_bytes(file), true)
		DirAccess.remove_absolute(file)


## a scene read from text holds more than it needs
func _repacked(scene: PackedScene) -> PackedScene:
	var root := scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	if root == null:
		return null
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed
