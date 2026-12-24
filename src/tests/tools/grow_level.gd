extends Node
## tools/godot.sh --headless res://tests/tools/grow_level.tscn -- <level.tscn> <recipe.txt> [old=<folder with the untouched level>]
## Writes the level in place. With old= it starts from the untouched copy, so a changed recipe can be run again.


func _ready() -> void:
	get_tree().quit(_grow(OS.get_cmdline_user_args()))


func _grow(args: PackedStringArray) -> int:
	if args.size() < 2 or not FileAccess.file_exists(args[0]) or (args.size() > 2 and not args[2].begins_with("old=")):
		printerr("usage: grow_level.tscn -- <level .tscn> <recipe> [old=<folder with the untouched level>]")
		return 2
	var path := ProjectSettings.localize_path(args[0])
	if args.size() > 2:
		var old := args[2].trim_prefix("old=")
		for file in DirAccess.get_files_at(path.get_base_dir()):
			if file.get_extension() == "tscn" and DirAccess.copy_absolute(old.path_join(file), ProjectSettings.globalize_path(path.get_base_dir().path_join(file))) != OK:
				printerr("ERROR: no %s in %s" % [file, old])
				return 2
	var recipe := LevelRecipe.read(args[1])
	var growth: LevelGrowth = LevelGrowth.grow(path, recipe) if recipe.errors.is_empty() else null
	for problem in recipe.errors + (growth.errors if growth != null else PackedStringArray()):
		printerr("ERROR: %s" % problem)
	if growth == null or not growth.errors.is_empty():
		return 1
	for note in growth.notes:
		print("note: %s" % note)
	for file: String in growth.texts:
		if growth.texts[file] != FileAccess.get_file_as_string(file):
			FileAccess.open(file, FileAccess.WRITE).store_string(growth.texts[file])
			print("wrote %s" % file)
	return 0
