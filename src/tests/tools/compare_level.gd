extends Node
## tools/godot.sh --headless res://tests/tools/compare_level.tscn -- <folder with the untouched level> <level.tscn> <recipe.txt>

const SHOWN := 60


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or not DirAccess.dir_exists_absolute(args[0]) or not FileAccess.file_exists(args[1]):
		printerr("usage: compare_level.tscn -- <folder with the untouched level> <level .tscn> <recipe>")
		get_tree().quit(2)
		return
	var recipe := LevelRecipe.read(args[2])
	for problem in recipe.errors:
		printerr("ERROR: %s" % problem)
	if not recipe.errors.is_empty():
		get_tree().quit(1)
		return
	var result := LevelComparison.compare(args[0], ProjectSettings.localize_path(args[1]), recipe)
	for note in result.notes:
		print("note: %s" % note)
	for difference in result.differences.slice(0, SHOWN):
		print("DIFFERENT: %s" % difference)
	print("%d differences" % result.differences.size())
	get_tree().quit(0 if result.differences.is_empty() else 1)
