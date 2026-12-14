extends TrialsTest

const LEVEL := "res://levels/level02/Level02.tscn"


func test_reloading_while_standing_on_a_checkpoint_does_not_take_it() -> void:
	var level: Node = await load_level(LEVEL)
	await physics_frames(30)
	var spot := _first_checkpoint().global_position
	await _stand_at(spot)
	check(_first_checkpoint().get("_is_active"), "standing on the checkpoint did not take it")
	check(level.get("_current_checkpoint") != null, "the level did not record the checkpoint")

	level = await load_level(LEVEL)
	await physics_frames(40)
	var fresh := _first_checkpoint()
	check(not fresh.get("_is_active"), "the checkpoint is already taken right after the reload")
	check(level.get("_current_checkpoint") == null, "the reloaded level starts with a checkpoint recorded")

	await _stand_at(spot)
	check(level.get("_current_checkpoint") == fresh.get_path(), "reaching the checkpoint after the reload did not record it")
	await release_inputs()


func test_checkpoint_touched_right_after_the_load_is_recorded() -> void:
	await load_level(LEVEL)
	var spot := _first_checkpoint().global_position
	GameManager.prepare_for_new_game()
	GameManager.load_level(LEVEL)
	await SceneChanger.scene_loaded
	await _stand_at(spot)
	await physics_frames(40)
	var level := get_tree().current_scene
	check(_first_checkpoint().get("_is_active"), "the checkpoint was not taken")
	check(level.get("_current_checkpoint") == _first_checkpoint().get_path(),
			"a checkpoint touched in the first moments of the level was not recorded")
	await release_inputs()


func _first_checkpoint() -> Node2D:
	for node in get_tree().get_nodes_in_group("checkpoints"):
		if not node.is_queued_for_deletion() and get_tree().current_scene.is_ancestor_of(node):
			return node
	return null


func _stand_at(spot: Vector2) -> void:
	player().get_node("HazardDetector").set_deferred("monitoring", false)
	for tick in 20:
		player().teleport(spot)
		player().velocity = Vector2.ZERO
		await physics_frames(1)
