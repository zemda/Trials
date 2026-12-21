extends PhaseTest


func test_a_block_over_the_player_waits_and_never_ejects() -> void:
	await stage([[1, -1, -2, 2, 2]])
	var block: PhaseBlock = get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 1)[0]
	put_player(Vector2(0.0, -1.0))
	await physics_frames(2)
	check(not block.is_solid() and block.collision_layer == 0, "the other group starts as a ghost")
	await jump_once(3)
	check(block.is_waiting() and not block.is_solid(), "a block that would swallow the player waits")
	check(block.collision_layer == 0, "a waiting block has no collision")
	var lag := 0
	var worst := 0
	var dead := false
	for tick in 90:
		await physics_frames(1)
		dead = dead or player().is_dead
		if block.is_waiting() and not block.overlaps_body():
			lag += 1
			worst = maxi(worst, lag)
		else:
			lag = 0
	check(not dead, "the player was not killed")
	check(worst <= 1, "the block turned solid within one tick of the player leaving (%d)" % worst)
	check(block.is_solid() and not block.is_waiting(), "the block ends solid")
	await settle(60)
	check_near(player().global_position.y - ORIGIN.y, -35.0, 1.0, "the player lands on top of the block it was inside")


func test_death_returns_to_the_start_state() -> void:
	await stage()
	await jump_once()
	await settle()
	check(controller.group == 1, "one jump left group B")
	player().die()
	await physics_frames(150)
	check(controller.group == 0, "death restored the start group (%d)" % controller.group)
	await settle()
