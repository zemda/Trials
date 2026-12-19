extends TrialsTest

const FROM := "res://levels/level06/Level06.tscn"
const WORKS := "res://levels/level07/Level07.tscn"


func test_rams_survive_arriving_from_the_previous_level() -> void:
	var level := await load_level(FROM)
	player().teleport(level.get_node("LevelDoneArea").global_position)
	await SceneChanger.scene_loaded
	await physics_frames(10)
	check(GameManager.current_level == WORKS, "the exit of level 6 did not lead to level 7")
	var rams := get_tree().get_nodes_in_group(Ram.GROUP)
	check(rams.size() == 5, "level 7 has %d rams, expected 5" % rams.size())
	for ram: Ram in rams:
		check(ram.state_name() != &"DEAD" and not ram.is_queued_for_deletion(), "a ram died while arriving from level 6")


func test_a_ram_below_its_own_levels_respawn_height_dies() -> void:
	var level := await load_level(WORKS) as LevelManager
	var ram: Ram = get_tree().get_nodes_in_group(Ram.GROUP)[0]
	ram.global_position.y = level.respawn_height + 50.0
	await physics_frames(5)
	check(ram.state_name() == &"DEAD" or ram.is_queued_for_deletion(), "a ram below the respawn height of its level did not die")
