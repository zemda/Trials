extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level01/Level01.tscn"
const FIRST_CHECKPOINT := Vector2(1688, -867)
const PITS_CHECKPOINT := Vector2(2360, -947)
const LAST_PIT_ONE_BLOCK := Vector2(2224, -1024)


func _jump_onto_the_raised_block() -> bool:
	await place(LAST_PIT_ONE_BLOCK)
	if not await run_and_jump_at(139.6, 1, 120):
		return check(false, "jump off the last block of the first pit %s" % where())
	return check(await until_landed(-58, 145.0, 150.0, 200), "land on the raised block between the pits %s" % where())


func test_the_raised_block_between_the_pits_holds_a_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(PITS_CHECKPOINT)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 1 has two checkpoints")
	check(checkpoint.global_position.distance_to(PITS_CHECKPOINT) < 1.0, "the second checkpoint stands on the raised block")
	if await _jump_onto_the_raised_block():
		await run_to(147.5, 1, 120)
		await stop()
		await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
		check(level._current_checkpoint == checkpoint.get_path(), "landing on the raised block takes the checkpoint")
	await finish()


func test_a_death_in_the_second_pit_does_not_replay_the_first() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(PITS_CHECKPOINT)
	if not await _jump_onto_the_raised_block():
		await finish()
		return
	await run_to(147.5, 1, 120)
	await stop()
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(152.0, 1, 120)
	check(await until(func() -> bool: return deaths > 0, 240) or deaths > 0, "running into the second pit kills")
	await wait_alive()
	await graphs_ready()
	deaths = 0
	check(cell().x > 143.0 and cell().x < 151.0, "the respawn is on the raised block, past the first pit %s" % where())
	await check_checkpoint_respawn_under_fire(checkpoint)
	await finish()


## The Lurker under the arch shoots knockback at anyone on the raised block, so a waiting player is nudged but never killed within a few seconds.
func check_checkpoint_respawn_under_fire(checkpoint: Checkpoint) -> void:
	check(level._current_checkpoint == checkpoint.get_path(), "the checkpoint between the pits is the current one")
	await die_and_respawn()
	check(player().global_position.distance_to(checkpoint.global_position) < 24.0, "the respawn is at the checkpoint (%s)" % where())
	await physics_frames(ticks(5.0))
	check(deaths == 0, "waiting 5 s after the respawn is safe (%d deaths)" % deaths)
	check(player().is_on_floor() and cell().x >= 143.0 and cell().x <= 150.9, "the player is still on the raised block %s" % where())


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()


const SLAB_TOP := Vector2(30.3, -29)
const LONG_PLATFORM_ROW := -42


func _stand(at: Vector2) -> void:
	await place(Vector2(at.x * T, at.y * T - 19.0))
	await until(func() -> bool: return player().is_on_floor(), 60)


## The author's way up from the slab: the long jump onto the staircase, its top step, then the single blocks.
func _climb_from_the_slab() -> bool:
	var hops := [[32.9, 29.7, 21.8, 4, -30], [22.9, 22.6, 19.0, -1, -33], [18.4, 19.9, 23.5, -1, -36],
			[23.0, 24.3, 27.5, -1, -38], [27.0, 28.3, 30.5, -1, -40], [30.0, 31.3, 35.5, -1, -42]]
	for step: Array in hops:
		if cell().y <= step[4] + 0.2:
			continue
		if not await hop(step[0], step[1], step[2], step[3]):
			return check(false, "main climb: hop to %.1f on row %d %s" % [step[2], step[4], where()])
	return landed_on(LONG_PLATFORM_ROW, 33.6, 40.4)


## Runs off the right end of the slab onto the spring and steers the launch onto the long platform.
func _spring_from_the_slab(jump_x: float) -> bool:
	await run_and_jump_at(jump_x, 1, 120)
	var launched := [false]
	var flight := func() -> bool:
		if player().velocity.y < -500.0:
			launched[0] = true
		if launched[0]:
			steer_to(37.0)
		else:
			hold(1 if cell().x < 43.8 else 0)
		return launched[0] and landed_on(LONG_PLATFORM_ROW, 33.6, 40.4)
	await until(flight, 300)
	await stop()
	return launched[0] and landed_on(LONG_PLATFORM_ROW, 33.6, 40.4)


func test_the_spring_past_the_slab_is_a_faster_way_to_the_long_platform() -> void:
	await begin(LEVEL)
	await _stand(Vector2(32.9, SLAB_TOP.y))
	var started := Engine.get_physics_frames()
	check(await _climb_from_the_slab(), "the staircase and the single blocks still lead to the long platform %s" % where())
	var climb := seconds_since(started)
	await _stand(SLAB_TOP)
	started = Engine.get_physics_frames()
	check(await _spring_from_the_slab(32.9), "a jump off the slab's end hits the spring and its launch reaches the long platform %s" % where())
	var spring := seconds_since(started)
	check(deaths == 0, "nobody dies (%d)" % deaths)
	check(spring < climb - 2.0, "the spring is faster than the climb (%.2f vs %.2f s)" % [spring, climb])
	metric("slab_climb_seconds", snappedf(climb, 0.01))
	metric("slab_spring_seconds", snappedf(spring, 0.01))
	await finish()


func test_the_spring_takes_a_late_jump_and_an_early_one_only_falls() -> void:
	await begin(LEVEL)
	for jump_x: float in [32.6, 33.2]:
		await _stand(SLAB_TOP)
		check(await _spring_from_the_slab(jump_x), "a jump at %.1f reaches the spring and the long platform %s" % [jump_x, where()])
	await _stand(SLAB_TOP)
	await run_and_jump_at(32.0, 1, 120)
	var landed := func() -> bool:
		hold(1 if cell().x < 43.8 else 0)
		return player().is_on_floor() and player().velocity.y >= 0.0 and cell().y > -29.0
	check(await until(landed, 300), "a jump at 32.0 falls short of the spring %s" % where())
	await stop()
	check(deaths == 0 and cell().x > 38.0 and cell().y > -25.0, "the miss lands alive on the seesaws or the first climb below, a normal fall %s" % where())
	await finish()


func test_a_player_who_lets_go_on_the_spring_bounces_and_can_still_steer_off() -> void:
	await begin(LEVEL)
	await _stand(SLAB_TOP)
	await run_and_jump_at(32.9, 1, 120)
	var launches := [0, false]
	var bounce := func() -> bool:
		if launches[0] == 0:
			hold(1 if cell().x < 43.8 else 0)
		else:
			hold(0)
		if player().velocity.y < -500.0 and not launches[1]:
			launches[0] += 1
		launches[1] = player().velocity.y < -500.0
		return launches[0] >= 3
	check(await until(bounce, 600), "with no input the spring throws the player up again and again (%d launches)" % launches[0])
	var back := func() -> bool:
		steer_to(37.0)
		return landed_on(LONG_PLATFORM_ROW, 33.6, 40.4)
	check(await until(back, 300), "steering left from a bounce still lands on the long platform %s" % where())
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await finish()


func _spider() -> Spider:
	for node in level.get_node("Enemies").get_children():
		if node is Spider:
			return node
	return null


func test_the_yoyo_spider_shoves_a_player_who_waits_under_it_down_to_the_ground() -> void:
	await begin(LEVEL)
	var spider := _spider()
	check(spider != null and spider.mode_name() == "yoyo", "a yo-yo spider hangs over the first climb")
	await _stand(Vector2(61.6, -12))
	check(await until(func() -> bool: return spider.touches > 0, ticks(5.0)), "the spider comes down on a player who waits on the block under it")
	check(await until(func() -> bool: return player().is_on_floor() and player().velocity.length() < 1.0 and cell().y > -9.0, ticks(3.0)), "the shove drops the player %s" % where())
	check(deaths == 0 and cell().x > 50.0 and cell().x < 66.0, "onto the ground at the foot of the climb, alive %s" % where())
	await die_and_respawn()
	check(_spider() != null and _spider().touches == 0, "the spider is back, unstartled, after a respawn")
	await finish()


func test_a_hop_timed_to_the_spider_passes_untouched() -> void:
	await begin(LEVEL)
	var spider := _spider()
	await _stand(Vector2(57.2, -9))
	var top_y := -18.5 * T
	check(await until(func() -> bool: return spider.body_center.y > top_y + 90.0, ticks(6.0)), "staging: the spider comes down")
	check(await until(func() -> bool: return spider.body_center.y < top_y + 60.0, ticks(6.0)), "staging: the spider climbs back")
	check(await hop(57.2, 58.6, 61.6) and landed_on(-12, 60.5, 63.4), "a hop onto the block as the spider climbs %s" % where())
	check(await hop(61.6, 62.6, 68.8) and player().is_on_floor() and cell().y <= -13.9 and cell().x > 65.5, "and straight on to the tall block %s" % where())
	check(spider.touches == 0 and deaths == 0, "never touched (%d touches)" % spider.touches)
	await finish()


func test_the_yoyo_spider_never_reaches_the_climb_above_it() -> void:
	await begin(LEVEL)
	var spider := _spider()
	await _stand(Vector2(61.6, -20))
	await physics_frames(ticks(4.5))
	check(spider.touches == 0, "a player standing on the block the spider hangs from is never touched")
	for wait in [0.0, 2.0]:
		await _stand(Vector2(67.3, -18))
		await physics_frames(ticks(wait))
		check(await hop(67.35, 65.65, 61.9) and landed_on(-20, 60.5, 63.4), "the hop from the single block onto it still lands %s" % where())
	check(spider.touches == 0 and deaths == 0, "never touched (%d touches)" % spider.touches)
	await finish()
