extends TrialsTest

const FROM := "res://levels/level07/Level07.tscn"
const TO := "res://levels/level08/Level08.tscn"


func test_crates_read_the_fall_limit_of_the_level_they_arrive_in() -> void:
	var level := await load_level(FROM)
	player().teleport(level.get_node("LevelDoneArea").global_position)
	await SceneChanger.scene_loaded
	await physics_frames(10)
	check(GameManager.current_level == TO, "the exit of level 7 did not lead to level 8")
	var crates := get_tree().get_nodes_in_group(HookCrate.GROUP)
	check(not crates.is_empty(), "level 8 has no hook crates")
	for crate: HookCrate in crates:
		check_near(crate.fall_limit(), (crate.owner as LevelManager).respawn_height + HookCrate.FALL_MARGIN, 0.01, "a crate took its fall limit from another level")
