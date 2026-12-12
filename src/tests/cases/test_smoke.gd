extends TrialsTest

const LEVELS := [
	"res://levels/level01/Level01.tscn",
	"res://levels/level02/Level02.tscn",
	"res://levels/level03/Level03.tscn",
	"res://levels/level04/Level04.tscn",
	"res://levels/level05/Level05.tscn",
	"res://levels/testing_level/test_lvl.tscn",
]


func test_levels_load_and_run() -> void:
	for path in LEVELS:
		var level := await load_level(path)
		if not check(level != null and level.scene_file_path == path, "level did not become the current scene: " + path):
			continue
		await physics_frames(120)
		check(is_instance_valid(player()) and player().is_inside_tree(), "player missing after loading " + path)
		check(level.is_in_group("gameplay_level"), "level is not in the gameplay_level group: " + path)


func test_the_run_goes_from_level_4_to_level_5_and_ends_there() -> void:
	var level := await load_level("res://levels/level04/Level04.tscn")
	check(level.next_level_path == "res://levels/level05/Level05.tscn", "Level 4 leads to %s" % level.next_level_path)
	level = await load_level("res://levels/level05/Level05.tscn")
	check(level.next_level_path == "", "Level 5 is the last level")
	check(not LeaderboardManager.was_skipped(), "Level 5 counts as part of the run")
