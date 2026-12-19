extends TrialsTest

const LEVELS := [
	"res://levels/level01/Level01.tscn",
	"res://levels/level02/Level02.tscn",
	"res://levels/level03/Level03.tscn",
	"res://levels/level04/Level04.tscn",
	"res://levels/level05/Level05.tscn",
	"res://levels/level06/Level06.tscn",
	"res://levels/level07/Level07.tscn",
	"res://levels/level08/Level08.tscn",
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


func test_the_run_goes_from_level_4_through_level_8_and_ends_there() -> void:
	for number in range(4, 8):
		var level := await load_level("res://levels/level%02d/Level%02d.tscn" % [number, number])
		var next := "res://levels/level%02d/Level%02d.tscn" % [number + 1, number + 1]
		check(level.next_level_path == next, "Level %d leads to %s" % [number, level.next_level_path])
		check(not level.get_node("LevelDoneArea").is_final_level, "the exit of Level %d leads on" % number)
		check(not LeaderboardManager.was_skipped(), "Level %d counts as part of the run" % number)
	var last := await load_level("res://levels/level08/Level08.tscn")
	check(last.next_level_path == "", "Level 8 is the last level")
	check(last.get_node("LevelDoneArea").is_final_level, "the exit of Level 8 ends the game")
	check(not LeaderboardManager.was_skipped(), "Level 8 counts as part of the run")


func test_walking_into_each_exit_from_level_5_ends_on_the_end_screen() -> void:
	await load_level("res://levels/level05/Level05.tscn")
	LeaderboardManager.set_skip_detection(true)
	for number in range(5, 9):
		var level := get_tree().current_scene
		var path := "res://levels/level%02d/Level%02d.tscn" % [number, number]
		if not check(level.scene_file_path == path, "the run is in %s, not %s" % [level.scene_file_path, path]):
			return
		await physics_frames(10)
		player().velocity = Vector2.ZERO
		player().global_position = level.get_node("LevelDoneArea").global_position
		await SceneChanger.scene_loaded
	check(get_tree().current_scene is EndScreen, "the run ends on the end screen")
	for frame in 20:
		await get_tree().process_frame
