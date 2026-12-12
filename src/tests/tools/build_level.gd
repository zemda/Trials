extends Node
## tools/godot.sh --headless res://tests/tools/build_level.tscn -- <description.txt> <output.tscn>


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("usage: build_level.tscn -- <description file> <output .tscn path>")
		get_tree().quit(2)
		return
	var source := args[0]
	var output := args[1]
	if not FileAccess.file_exists(source):
		printerr("ERROR: description file '%s' not found" % source)
		get_tree().quit(2)
		return
	var script_path := output.get_base_dir().path_join(output.get_file().get_basename().to_lower() + ".gd")
	var made_script := not FileAccess.file_exists(script_path)
	if made_script:
		var script_file := FileAccess.open(script_path, FileAccess.WRITE)
		if script_file == null:
			printerr("ERROR: cannot write '%s'" % script_path)
			get_tree().quit(2)
			return
		script_file.store_string("extends LevelManager\n")
		script_file.close()

	var result := LevelBuilder.build(FileAccess.get_file_as_string(source), _res_path(script_path))
	var errors: PackedStringArray = result["errors"]
	if not errors.is_empty():
		if made_script:
			DirAccess.remove_absolute(script_path)
		for message in errors:
			printerr("ERROR: %s: %s" % [source, message])
		get_tree().quit(1)
		return
	var save_result := ResourceSaver.save(result["scene"], output)
	if save_result != OK:
		printerr("ERROR: could not save '%s' (error %d)" % [output, save_result])
		get_tree().quit(1)
		return
	print("built %s from %s" % [output, source])
	get_tree().quit(0)


## The generated script must be loadable by its res:// path, absolute disk paths are mapped back.
func _res_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return path
	return ProjectSettings.localize_path(path)
