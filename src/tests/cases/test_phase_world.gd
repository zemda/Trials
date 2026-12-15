extends PhaseTest


func _ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(ORIGIN + from, ORIGIN + to, mask)
	return level.get_world_2d().direct_space_state.intersect_ray(query)


func test_rays_hit_solid_blocks_and_pass_ghosts() -> void:
	await stage([[0, 6, -2, 2, 2], [1, 10, -2, 2, 2]])
	var from := Vector2(60.0, -16.0)
	var to := Vector2(250.0, -16.0)
	for mask in [1, 3]:
		var solid_hit := _ray(from, to, mask)
		check(not solid_hit.is_empty() and absf(solid_hit.position.x - (ORIGIN.x + 96.0)) < 1.0, "a solid block stops a ray (mask %d)" % mask)
	var past := _ray(Vector2(120.0, -16.0), to, 1)
	check(past.is_empty(), "a ghost block stops no ray")
	controller.swap()
	await physics_frames(6)
	var swapped_hit := _ray(Vector2(120.0, -16.0), to, 1)
	check(not swapped_hit.is_empty() and absf(swapped_hit.position.x - (ORIGIN.x + 160.0)) < 1.0, "after the swap the other group stops the ray")
	check(_ray(from, Vector2(150.0, -16.0), 1).is_empty(), "the old group no longer stops it")


func test_a_projectile_collides_with_solid_blocks_only() -> void:
	await stage([[0, 6, -2, 2, 2], [1, 10, -2, 2, 2]])
	var shot: Projectile = load("res://nodes/projectile/Projectile.tscn").instantiate()
	level.add_child(shot)
	shot.global_position = ORIGIN + Vector2(60.0, -16.0)
	var hit := shot.test_move(shot.global_transform, Vector2(40.0, 0.0))
	check(hit, "a projectile is stopped by a solid block")
	shot.global_position = ORIGIN + Vector2(135.0, -16.0)
	check(not shot.test_move(shot.global_transform, Vector2(40.0, 0.0)), "a projectile flies through a ghost block")
	shot.queue_free()


func test_no_catch_running_over_an_l_shape_of_one_group() -> void:
	await stage([[0, 4, -3, 1, 3], [0, 5, -1, 3, 1], [0, 8, -1, 6, 1]])
	put_player(Vector2(90.0, -19.0))
	await physics_frames(5)
	press("move_left")
	await physics_frames(40)
	release("move_left")
	press("move_right")
	var worst_stall := 0
	var last := player().global_position.x
	var stall := 0
	for tick in 120:
		await physics_frames(1)
		var x := player().global_position.x
		if x - last < 0.5 and tick > 5 and x < ORIGIN.x + 190.0:
			stall += 1
			worst_stall = maxi(worst_stall, stall)
		else:
			stall = 0
		last = x
	release("move_right")
	check(worst_stall <= 3, "running along the shape never stalls (%d)" % worst_stall)
	check(player().global_position.x > ORIGIN.x + 200.0, "the player crossed the whole shape (%.1f)" % player().global_position.x)


func test_no_catch_on_a_flat_run_made_of_abutting_rectangles() -> void:
	await stage([[0, 4, -1, 3, 1], [0, 7, -1, 3, 1], [0, 10, -1, 3, 1]])
	var top := ORIGIN.y - 16.0
	put_player(Vector2(70.0, -19.0))
	await physics_frames(30)
	press("move_right")
	var low := 1000.0
	var high := -1000.0
	for tick in 90:
		await physics_frames(1)
		if player().global_position.x > ORIGIN.x + 100.0 and player().global_position.x < ORIGIN.x + 190.0:
			low = minf(low, player().global_position.y - top)
			high = maxf(high, player().global_position.y - top)
	release("move_right")
	check(player().global_position.x > ORIGIN.x + 200.0, "the player ran across (%.1f)" % player().global_position.x)
	check(high - low < 0.2, "the height is steady across the seams (%.3f)" % (high - low))
	check(player().is_on_floor() or player().global_position.y < top, "the player did not sink in")


func test_sliding_along_the_wall_of_an_l_shape_does_not_catch() -> void:
	await stage([[0, 4, -6, 1, 3], [0, 4, -3, 1, 3]], 1200.0, 0)
	put_player(Vector2(46.0, -96.0))
	player().velocity = Vector2.ZERO
	press("move_left")
	var fall_time := 0
	for tick in 60:
		await physics_frames(1)
		fall_time += 1
		if player().is_on_floor():
			break
	release("move_left")
	check(player().is_on_floor(), "the player slid down the stacked wall to the floor (ticks %d)" % fall_time)


func test_cost_of_swaps_and_idle_ticks_with_200_blocks() -> void:
	var blocks: Array = []
	for i in 200:
		blocks.append([i % 2, 10 + (i / 2) * 2 % 400, -3 - i % 7 * 2, 1, 1])
	await stage(blocks, 6000.0)
	var started := Time.get_ticks_usec()
	for i in 100:
		controller.swap()
	var per_swap := float(Time.get_ticks_usec() - started) / 100.0
	await physics_frames(10)
	var idle_start := Time.get_ticks_usec()
	await physics_frames(200)
	var per_tick := float(Time.get_ticks_usec() - idle_start) / 200.0
	await stage([], 6000.0)
	await physics_frames(10)
	var base_start := Time.get_ticks_usec()
	await physics_frames(200)
	var base_tick := float(Time.get_ticks_usec() - base_start) / 200.0
	metric("phase_swap_us_200_blocks", snappedf(per_swap, 0.1))
	metric("phase_idle_tick_us_200_blocks", snappedf(per_tick, 0.1))
	metric("phase_idle_tick_us_no_blocks", snappedf(base_tick, 0.1))
	check(per_swap < 2000.0, "a swap costs under 2 ms (%.1f us)" % per_swap)


func test_the_same_inputs_give_the_same_run() -> void:
	var first := await _scripted_run()
	var second := await _scripted_run()
	check(first == second, "two runs of the same inputs match: %s vs %s" % [first, second])


func _scripted_run() -> Array:
	await stage([[1, 2, -2, 2, 1], [0, 6, -2, 2, 1], [1, 10, -3, 2, 1]])
	var trace: Array = []
	press("move_right")
	for step in 6:
		await jump_once(4)
		press("move_right")
		await physics_frames(50)
		trace.append(snappedf(player().global_position.x - ORIGIN.x, 0.001))
		trace.append(snappedf(player().global_position.y - ORIGIN.y, 0.001))
	release("move_right")
	trace.append_array(swaps)
	return trace
