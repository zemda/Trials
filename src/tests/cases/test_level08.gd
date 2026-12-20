extends "res://tests/routes/level08_route.gd"
## Level 8 "Hoist": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const EXIT_CELL := Vector2(360.5, -57)
const SPREAD_RUNS := 6
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(40.5, 60), Vector2(76.5, 57), Vector2(131.5, 47), Vector2(152.5, 30), Vector2(203.5, 30), Vector2(217.5, 16), Vector2(250.5, -33), Vector2(313.5, -37)]


func _band(results: Array[bool], index: int) -> int:
	if index < 0 or not results[index]:
		return 0
	var low := index
	while low > 0 and results[low - 1]:
		low -= 1
	var high := index
	while high < results.size() - 1 and results[high + 1]:
		high += 1
	return high - low + 1


func _count(matches: Callable) -> int:
	var found := 0
	var pending: Array[Node] = [level]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if matches.call(node):
			found += 1
		pending.append_array(node.get_children())
	return found


func _sweep(play: Callable, values: Array, leg_index: int) -> Array[bool]:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await respawn_at(leg_index)
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0)
		await release_inputs()
	return results


func _rail_at_rest(rail: RailHook) -> bool:
	return rail._tick < 30 and (rail.mode == RailHook.Mode.CYCLE or rail._distance == 0.0) and not rail.is_ridden()


func test_route_clears_the_level() -> void:
	await begin()
	check(Engine.get_physics_frames() - entered_at < START_TICKS, "the graphs are ready before the run starts (%d ticks)" % (Engine.get_physics_frames() - entered_at))
	await check_play()


func test_first_car() -> void:
	await check_leg_alone(0)


func test_changeover() -> void:
	await check_leg_alone(1)


func test_crane() -> void:
	await check_leg_alone(2)


func test_lift() -> void:
	await check_leg_alone(3)


func test_counterweight() -> void:
	await check_leg_alone(4)


func test_first_throw() -> void:
	await check_leg_alone(5)


func test_stack_and_breakout() -> void:
	await check_leg_alone(6)


func test_relay() -> void:
	await check_leg_alone(7)


func test_last_line() -> void:
	await check_leg_alone(8)


func test_margin_lift() -> void:
	var steps := 20
	var fracs: Array = []
	for i in steps:
		fracs.append(i / float(steps))
	var results := await _sweep(play_lift, fracs, 3)
	var band := _band(results, roundi(LIFT_SAW_FRAC * steps))
	var safe := results.count(true)
	var saw := saw_near(Vector2(139, 34))
	metric("lift_band_seconds", snappedf(band / float(steps) * saw.cycle_length() / saw.speed, 0.01))
	metric("lift_safe_share", snappedf(safe / float(steps), 0.01))
	check(band >= 4, "the lift clears with the saw anywhere in a window of %d of %d phases" % [band, steps])


func test_margin_crane_shot() -> void:
	var delays: Array = range(0, 12)
	var swing := func(delay: int) -> bool:
		return await play_crane_step() and await play_crane_swing(delay)
	var results := await _sweep(swing, delays, 2)
	var band := _band(results, CRANE_SHOT_DELAY)
	metric("crane_shot_band_seconds", snappedf(seconds(band), 0.01))
	check(band >= 6, "the crane swing tolerates the shot at any of %d ticks in a row" % band)


func test_margin_first_throw() -> void:
	var fracs: Array = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95]
	var results := await _sweep(play_first_throw, fracs, 5)
	var band := _band(results, fracs.find(THROW_FRAC))
	metric("first_throw_frac_band", band)
	check(band >= 5, "the first throw clears at %d throw strengths in a row" % band)


func test_margin_stack() -> void:
	var fracs: Array = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95]
	var results := await _sweep(play_stack, fracs, 6)
	var band := _band(results, fracs.find(THROW_FRAC))
	metric("stack_frac_band", band)
	check(band >= 5, "the stack clears at %d throw strengths in a row" % band)


func test_margin_breakout() -> void:
	var speeds: Array = range(-400, -49, 50)
	var breakout := func(shot_vy: float) -> bool:
		return await play_stack() and await play_breakout(BREAKOUT_TICKS, shot_vy)
	var results := await _sweep(breakout, speeds, 6)
	var band := _band(results, speeds.find(int(BREAKOUT_SHOT_VY)))
	metric("breakout_shot_band_seconds", snappedf(band * 50.0 / 980.0, 0.01))
	check(band >= 3, "the breakout shot tolerates %d speeds in a row" % band)


func test_margin_relay() -> void:
	var leads: Array = range(15, 156, 20)
	var results := await _sweep(play_relay, leads, 7)
	var band := _band(results, leads.find(int(RELAY_SAW_LEAD)))
	metric("relay_saw_band_px", band * 20)
	metric("relay_saw_band_seconds", snappedf(band * 20.0 / saw_near(Vector2(275, -47)).speed, 0.01))
	check(band >= 2, "the relay clears with the saw in a window of %d leads" % band)


func test_margin_last_line() -> void:
	var speeds: Array = range(-550, -49, 50)
	var shot := func(shot_vy: float) -> bool:
		return await play_last_line(LAST_LINE_TICKS, shot_vy)
	var shots := await _sweep(shot, speeds, 8)
	var shot_band := _band(shots, speeds.find(int(BREAKOUT_SHOT_VY)))
	metric("last_line_shot_band_seconds", snappedf(shot_band * 50.0 / 980.0, 0.01))
	var holds: Array = range(30, 181, 15)
	var held := await _sweep(play_last_line, holds, 8)
	metric("last_line_hold_band", _band(held, holds.find(LAST_LINE_TICKS)))
	check(shot_band >= 3, "the last line tolerates %d shot speeds in a row" % shot_band)


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 08", "the level is named Level 08")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		var flag := checkpoint_at(cell_at)
		check(flag.global_position.distance_to(cell_at * T) < 24.0 and (flag.global_position + flag.pole_base_offset()).distance_to(cell_at * T) < 12.0, "a checkpoint stands at %s" % cell_at)
	var kinds := {
		"rail hooks": func(n: Node) -> bool: return n is RailHook,
		"waiting rail hooks": func(n: Node) -> bool: return n is RailHook and n.mode == RailHook.Mode.RIDE,
		"switched rail hooks": func(n: Node) -> bool: return n is RailHook and n.channel != "",
		"hook crates": func(n: Node) -> bool: return n is HookCrate,
		"plain hook points": func(n: Node) -> bool: return n is HookPoint and not n is RailHook and not n.get_parent() is Node2D and not n.is_fragile(),
		"one-shot hook points": func(n: Node) -> bool: return n is HookPoint and n.is_fragile() and n.one_time_use_chance == 1.0,
		"pressure plates": func(n: Node) -> bool: return n is SwitchPlate,
		"rail saws": func(n: Node) -> bool: return n is RailSaw,
		"spitters": func(n: Node) -> bool: return n is Enemy,
	}
	for kind in kinds:
		check(_count(kinds[kind]) > 0, "the level has %s" % kind)
	check(_count(func(n: Node) -> bool: return n is HookPoint and n.is_fragile() and n.one_time_use_chance < 1.0) == 0, "no hook point is a gamble")
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("sky_dawn") and background.zone_theme == ThemeFiles.named("cave") and is_finite(background.zone_below), "cave scenery below the surface, dawn sky above")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)
		check(start_of(index).is_latest(), "checkpoint %d is still the latest" % index)


func test_objects_come_back_after_a_death() -> void:
	await begin()
	var homes := {}
	for crate: HookCrate in level.get_node("Crates").get_children():
		homes[crate] = crate.home
	var plate := all_of("SwitchPlate")[0] as SwitchPlate
	await respawn_at(2)
	var step := crate_near(Vector2(72, 56))
	check(await play_crane_step(), "the crane step is played: %s" % failure)
	check(step.global_position.distance_to(homes[step]) > 100.0, "the step crate was pulled out")
	player().die()
	await wait_for_the_respawn()
	check(step.global_position.distance_to(homes[step]) < 2.0, "the step crate is home after the death")
	check(await play_crane_step() and await play_crane_swing(), "the crane is played again: %s" % failure)
	await stand_at(131.5)
	await wait(5)
	check(start_of(3).is_latest(), "checkpoint 3 is the latest")
	var left := {}
	for crate in homes:
		left[crate] = crate.global_position
	player().die()
	await wait_for_the_respawn()
	for crate in homes:
		check(crate.global_position.distance_to(left[crate]) < 2.0, "a crate stays where it was left after the death")
	await begin()
	await respawn_at(4)
	plate = all_of("SwitchPlate")[0] as SwitchPlate
	homes.clear()
	for crate: HookCrate in level.get_node("Crates").get_children():
		homes[crate] = crate.home
	var counter := crate_near(Vector2(158, 22))
	var rail := rail_near(Vector2(174, 23))
	check(await place_the_counterweight(), "the counterweight is placed: %s" % failure)
	await wait(60)
	player().die()
	await wait_for_the_respawn()
	check(not plate.is_on() and not rail.active, "the plate and the rail are off after the death")
	check(counter.global_position.distance_to(homes[counter]) < 2.0, "the counterweight crate is home")
	check(_rail_at_rest(rail), "the rail is back at rest")
	check(await play_counterweight(), "the counterweight is played: %s" % failure)
	player().die()
	await wait_for_the_respawn()
	check(plate.is_on() and rail.active and counter.global_position.distance_to(homes[counter]) > 8.0, "the counterweight stays down and the rail stays live")
	await begin()
	await respawn_at(8)
	var one_shot := point_near(Vector2(348, -62))
	check(await play_last_line(), "the last line is played: %s" % failure)
	await wait(30)
	check(not is_instance_valid(one_shot) or one_shot.is_queued_for_deletion(), "the one-shot hook point is used up")
	player().die()
	await wait_for_the_respawn()
	var again := point_near(Vector2(348, -62))
	check(again != null and again.global_position.distance_to(Vector2(348, -62) * T) < 24.0 and again.is_fragile(), "the one-shot hook point is back")
	for each: RailHook in all_of("RailHook"):
		if each.channel == "":
			check(_rail_at_rest(each), "a free rail hook is back at rest")


func test_crane_crate_in_the_pit() -> void:
	await begin()
	await respawn_at(2)
	var crate := crate_near(CRANE_CRATE)
	check(await play_crane_step(), "the crane step is played: %s" % failure)
	await stand_at(106.2)
	check(await shoot(crate.global_position), "the shot at the crate fits the mouse: %s" % failure)
	check(await hooked_within(45) and grappling_hook().is_pulling(), "the hook pulls the crate")
	await until(func() -> bool: return crate.global_position.x < 119.0 * T, 300)
	await drop_the_crate()
	await wait(90)
	check(crate.global_position.y > 52.0 * T and crate.global_position.x < 120.0 * T, "the crate is in the pit")
	hold(1)
	await until(func() -> bool: return deaths > 0, 240)
	hold(0)
	check(deaths > 0, "the pit kills the player")
	await wait_for_the_respawn()
	check(crate.global_position.distance_to(crate.home) < 2.0, "the crate is home again")
	check(crate.home.distance_to(CRANE_CRATE * T + Vector2(HookCrate.HALF, 0.0)) < 24.0, "the crate's home is the crane shelf")


func test_crane_pit_needs_the_crate() -> void:
	await begin()
	await respawn_at(2)
	check(await play_crane_step(), "the crane step is played: %s" % failure)
	await stand_at(97.5)
	hold(1)
	await until(func() -> bool: return cell().x >= 106.4, 120)
	await jump()
	for i in 120:
		await wait(1)
		release_jump_after_the_peak()
		if deaths > 0 or (i > 5 and player().is_on_floor()):
			break
	hold(0)
	check(deaths > 0 or cell().x < 120.0, "the pit cannot be crossed without the crate")


func test_counterweight_crate_stays_reachable() -> void:
	await begin()
	await respawn_at(4)
	check(await place_the_counterweight(), "the counterweight is placed: %s" % failure)
	var crate := crate_near(Vector2(158, 22))
	var resting := crate.global_position
	check(await shoot(crate.global_position), "the shot at the crate fits the mouse: %s" % failure)
	check(await hooked_within(45), "the hook catches the resting crate")
	await release_inputs()
	await wait(30)
	check(crate.global_position.distance_to(resting) < 2.0, "the crate on the plate does not move")
	await begin()
	await respawn_at(4)
	crate = crate_near(Vector2(158, 22))
	var plate := all_of("SwitchPlate")[0] as SwitchPlate
	var still := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.y > 28.0 * T
	await stand_at(168.0)
	check(await shoot(crate.global_position) and await hooked_within(45) and grappling_hook().is_pulling(), "the crate can be pulled off the shelf")
	await until(still, 300)
	await drop_the_crate()
	check(not plate.is_on() and crate.global_position.x < 168.0 * T, "the crate lands short of the plate")
	await stand_at((plate.global_position.x + HookCrate.HALF + HookCrate.PLAYER_HALF + crate.stop_gap) / T)
	check(await shoot(crate.global_position) and await hooked_within(45) and grappling_hook().is_pulling(), "the crate can be pulled again")
	await wait(10)
	await until(still, 300)
	await drop_the_crate()
	check(plate.is_on(), "the crate reaches the plate")


func test_breakout_hook_needs_the_throw() -> void:
	await begin()
	await respawn_at(6)
	check(await play_stack(), "the stack is played: %s" % failure)
	var point := point_near(Vector2(229, -38))
	var hooked := 0
	for x in [213.5, 216.5, 219.5, 222.5, 225.5]:
		await stand_at(x)
		if await shoot(bite(point)) and await hooked_within(40):
			hooked += 1
		await release_inputs()
		await wait(10)
	check(hooked == 0, "the breakout hook point is out of reach from the top ledge (%d hooked)" % hooked)


func test_frame_cost_of_the_relay() -> void:
	await begin()
	await respawn_at(7)
	var stats := {"worst": 0.0, "total": 0.0, "ticks": 0, "playing": true}
	var measure := func() -> void:
		while stats.playing:
			var before := Time.get_ticks_usec()
			await get_tree().physics_frame
			var cost := (Time.get_ticks_usec() - before) / 1000.0
			stats.worst = maxf(stats.worst, cost)
			stats.total += cost
			stats.ticks += 1
	measure.call()
	var ok := await play_relay()
	stats.playing = false
	await wait(2)
	check(ok, "the relay is played: %s" % failure)
	metric("relay_frame_ms_mean", snappedf(stats.total / maxi(stats.ticks, 1), 0.001))
	metric("relay_frame_ms_worst", snappedf(stats.worst, 0.001))
	check(stats.total / maxi(stats.ticks, 1) < 4.0, "the relay's mean frame cost stays under 4 ms")


func test_relay_runs_past_the_spitter() -> void:
	var passed := 0
	for run in SPREAD_RUNS:
		await begin()
		await respawn_at(7)
		await wait(run * 7)
		var ok := await play_relay()
		passed += int(ok and deaths == 0)
		await release_inputs()
	metric("relay_runs_passed", "%d/%d" % [passed, SPREAD_RUNS])
	check(passed == SPREAD_RUNS, "the relay clears from %d different spitter phases (%d)" % [SPREAD_RUNS, passed])
