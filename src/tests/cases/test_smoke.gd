extends TrialsTest

const TESTING_LEVEL := "res://levels/testing_level/test_lvl.tscn"


func test_levels_load_and_run() -> void:
	var paths: Array = LevelCatalog.levels.map(func(level: LevelCatalog.Level) -> String: return level.path)
	paths.append(TESTING_LEVEL)
	for path: String in paths:
		var level := await load_level(path)
		if not check(level != null and level.scene_file_path == path, "level did not become the current scene: " + path):
			continue
		await physics_frames(120)
		check(is_instance_valid(player()) and player().is_inside_tree(), "player missing after loading " + path)
		check(level.is_in_group("gameplay_level"), "level is not in the gameplay_level group: " + path)
