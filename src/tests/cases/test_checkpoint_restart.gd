extends TrialsTest

const LEVEL := "res://levels/level02/Level02.tscn"


func test_the_key_sends_the_player_back_to_the_checkpoint_and_counts_a_death() -> void:
	var level: Node = await load_level(LEVEL)
	var flag: Node2D = get_tree().get_nodes_in_group("checkpoints")[0]
	player().get_node("HazardDetector").set_deferred("monitoring", false)
	for tick in 20:
		player().teleport(flag.global_position)
		player().velocity = Vector2.ZERO
		await physics_frames(1)
	check(level.current_checkpoint() != null, "the checkpoint was not reached")
	var deaths: int = GameManager.session.record.total_deaths()
	var spot: Vector2 = level.respawn_position()
	player().teleport(spot + Vector2(120, 0))
	await physics_frames(5)
	await between_ticks()
	press(RestartInput.ACTION)
	await physics_frames(2)
	await release_inputs()
	await physics_frames(90)
	check(GameManager.session.record.total_deaths() == deaths + 1, "the key did not count one death")
	check(player().global_position.distance_to(spot) < 40.0, "the player is not back at the checkpoint")
