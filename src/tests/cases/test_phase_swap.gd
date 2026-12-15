extends PhaseTest


func test_a_ground_jump_swaps_once() -> void:
	await stage([[1, 3, -3, 1, 1]])
	await jump_once()
	check(swaps == [1], "one jump swaps to B once (swaps %s)" % [swaps])
	check(jumps[0] == 1, "one jump signal (%d)" % jumps[0])
	await settle()
	check(swaps == [1], "landing does not swap (swaps %s)" % [swaps])


func test_every_second_jump_returns_to_a() -> void:
	await stage()
	for i in 3:
		await jump_once()
		await settle()
	check(swaps == [1, 0, 1], "three jumps give B, A, B (swaps %s)" % [swaps])


func test_a_held_jump_swaps_once_per_jump() -> void:
	await stage()
	await release_inputs()
	await between_ticks()
	press("move_up")
	await physics_frames(120)
	await release_inputs()
	check(swaps.size() == jumps[0], "swaps %d match jumps %d while the key stays down" % [swaps.size(), jumps[0]])
	check(jumps[0] >= 1, "the held key jumped")


func test_a_coyote_jump_swaps_once() -> void:
	await stage([], 300.0)
	put_player(Vector2(140.0, 0.0))
	await physics_frames(5)
	press("move_right")
	for tick in 200:
		await physics_frames(1)
		if not player().is_on_floor():
			break
	await physics_frames(2)
	await between_ticks()
	press("move_up")
	await physics_frames(6)
	await release_inputs()
	check(swaps == [1], "a coyote jump swaps once (swaps %s, jumps %d)" % [swaps, jumps[0]])


func test_a_wall_jump_swaps_once() -> void:
	await stage([[0, 1, -20, 1, 20]])
	put_player(Vector2(4.0, -200.0))
	controller.active = false
	await release_inputs()
	press("move_right")
	press("move_up")
	await physics_frames(3)
	release("move_up")
	await physics_frames(20)
	check(player().is_on_wall_only(), "the player is on the wall (at %s)" % [player().global_position - ORIGIN])
	controller.active = true
	swaps.clear()
	jumps[0] = 0
	await between_ticks()
	release("move_right")
	press("move_up")
	press("move_left")
	await physics_frames(3)
	await release_inputs()
	check(swaps.size() == 1 and jumps[0] == 1, "a wall jump swaps once (swaps %s, jumps %d)" % [swaps, jumps[0]])


func test_a_jump_swaps_on_its_first_tick() -> void:
	await stage()
	await between_ticks()
	var before := Engine.get_physics_frames()
	var at := [-1]
	controller.swapped.connect(func(_group: int) -> void: at[0] = Engine.get_physics_frames())
	press("move_up")
	await physics_frames(4)
	await release_inputs()
	check(at[0] >= 0 and at[0] - before <= 2, "the swap came on the tick of the jump (%d ticks after the press)" % (at[0] - before))


func test_a_spring_launch_does_not_swap() -> void:
	await stage()
	player().launch(Vector2(0.0, -620.0))
	await physics_frames(30)
	check(swaps.is_empty() and jumps[0] == 0, "a launch does not swap (swaps %s)" % [swaps])
	await settle(120)


func test_walking_falling_and_pressing_other_keys_do_not_swap() -> void:
	await stage([], 300.0)
	press("move_right")
	await physics_frames(60)
	press("move_left")
	await physics_frames(60)
	await release_inputs()
	check(swaps.is_empty(), "walking does not swap")
	put_player(Vector2(0.0, -300.0))
	await physics_frames(60)
	check(swaps.is_empty(), "falling does not swap")
	await between_ticks()
	press("move_down")
	await physics_frames(10)
	await release_inputs()
	check(swaps.is_empty(), "other keys do not swap")


func test_a_jump_in_the_air_without_a_second_jump_does_not_swap() -> void:
	await stage()
	await jump_once()
	await physics_frames(10)
	await between_ticks()
	press("move_up")
	await physics_frames(4)
	await release_inputs()
	check(swaps == [1], "a press in the air does not swap again (swaps %s)" % [swaps])
	await settle()


func test_a_jump_of_a_dead_player_does_not_swap() -> void:
	await stage()
	await between_ticks()
	player().die()
	press("move_up")
	await physics_frames(3)
	await release_inputs()
	check(swaps.is_empty(), "a dying player does not swap (swaps %s)" % [swaps])
	await physics_frames(90)
