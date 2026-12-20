extends "res://tests/routes/level06_route.gd"


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_breath() -> void:
	await check_leg_alone(0)


func test_two_colours() -> void:
	await check_leg_alone(1)


func test_silk_gate() -> void:
	await check_leg_alone(2)


func test_weathervane() -> void:
	await check_leg_alone(3)


func test_lock() -> void:
	await check_leg_alone(4)


func test_thermal() -> void:
	await check_leg_alone(5)


func test_two_lids() -> void:
	await check_leg_alone(6)


func test_summit() -> void:
	await check_leg_alone(7)


func test_structure() -> void:
	await begin()
	check(level.level_name == "Level 06", "level name (got '%s')" % level.level_name)
	check(level.get_node_or_null("LevelDoneArea") != null, "it has an exit")
	check(checkpoints().size() == leg_count() - 1, "%d checkpoints" % (leg_count() - 1))
	for i in range(1, leg_count()):
		var flag := start_of(i)
		check((flag.global_position + flag.pole_base_offset()).distance_to(leg_from(i) * T) < 12.0, "checkpoint %d is where the route expects it" % i)
	check(ctl != null and ctl.get_parent() == level, "the phase controller is a direct child of the level")
	var threads := [[Vector2(19, -54), "yoyo"], [Vector2(27, -56), "yoyo"], [Vector2(35, -58), "yoyo"], [Vector2(19, -78), "abseil"], [Vector2(10, -213), "swing"]]
	check(spiders().size() == threads.size(), "%d spiders (got %d)" % [threads.size(), spiders().size()])
	for entry: Array in threads:
		var spider := spider_near(entry[0])
		check(spider.mode_name() == entry[1], "the spider at %s works a %s thread (got %s)" % [entry[0], entry[1], spider.mode_name()])
		check(spider.lethal == (entry[1] == "swing"), "only the summit spider kills (%s)" % entry[0])
	var hook_points := level.find_children("*", "HookPoint", true, false)
	check(hook_points.size() == 1 and not hook_points[0].is_fragile(), "one hook point, and it never breaks")
	check(winds().size() == 8, "8 wind zones (got %d)" % winds().size())
	check(get_tree().get_nodes_in_group(Rope.GROUP).size() == 2, "two ropes")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await begin()
	for i in range(1, leg_count()):
		await respawn_at(i)
		var group := ctl.group
		await physics_frames(90)
		var spot := leg_from(i)
		check(not player().is_dead and player().is_on_floor(), "checkpoint %d: standing after the respawn %s" % [i, where()])
		check(absf(cell().x - spot.x) < 1.5 and absf(cell().y - spot.y) < 0.6, "checkpoint %d: respawned on its flag %s" % [i, where()])
		check(ctl.group == group and ctl.group == ctl._checkpoint_group, "checkpoint %d: the colours it saw come back" % i)


func test_spiders_and_wind_restart_the_same_after_a_death() -> void:
	await begin()
	var zones := winds()
	var first := _sample_world(zones)
	await physics_frames(200)
	await respawn_at(6)
	var died_at := Engine.get_physics_frames()
	player().die()
	await wait_for_the_respawn()
	for zone: WindZone in zones:
		check(zone._base >= died_at and zone._base <= died_at + 2, "the wind cycle restarts on the death frame (%d, died at %d)" % [zone._base, died_at])
	var again := _sample_world(zones)
	for key: String in first:
		if key.begins_with("wind "):
			check(first[key] == again[key], "%s blows the same after a death" % key)
	var spider_lag: int = again["spider_born"] - again["wind_base"]
	metric("spider_lag_behind_wind_after_death_ticks", spider_lag)
	metric("spider_lag_behind_wind_at_load_ticks", first["spider_born"] - first["wind_base"])
	var delay_ticks := ceili(get_tree().current_scene.respawn_delay * Engine.physics_ticks_per_second)
	check(spider_lag < delay_ticks + 30, "spiders come back within half a second of the respawn (%d ticks)" % spider_lag)
	check(spiders().size() == 5, "all five spiders are back")
	for spider: Spider in spiders():
		var before: Dictionary = first["spiders"].get(spider.home, {})
		check(not before.is_empty() and spider.mode_name() == before["mode"], "the spider at %s keeps its %s thread" % [spider.home / T, before.get("mode", "?")])
		check(again["spiders"][spider.home]["tick"] < 60, "the spider at %s starts its rhythm afresh" % [spider.home / T])


func test_the_summit_shelf_ends_in_the_pit() -> void:
	await begin()
	await respawn_at(7)
	hold(-1)
	check(await until_dead(300), "summit: off the shelf into the pit kills")
	await wait_for_the_respawn()


func _place(at: Vector2) -> void:
	player().teleport(at * T + Vector2(0.0, -1.0))
	player().velocity = Vector2.ZERO
	player().reset_physics_interpolation()
	await physics_frames(3)


func _fall_into_the_valve(hole: Vector2) -> void:
	await _place(Vector2(hole.x, hole.y - 0.6))
	check(await until(func() -> bool: return player().velocity.y < -500.0, 120), "valve at %.0f: falling into the hole throws you back up" % hole.y)
	await until(func() -> bool: return player().velocity.y > 0.0, 120)
	check(await glide(hole.x - 3.0, hole.y, 2.0, 52.0, 200), "valve at %.0f: back on the deck %s" % [hole.y, where()])


func _dead_and_back() -> void:
	player().die()
	await wait_for_the_respawn()


## staging only: the summit sweeps land on the summit again and again and must not end the level
func _close_the_exit() -> void:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)


func test_no_soft_locks_at_the_risky_places() -> void:
	await begin()
	await respawn_at(2)
	await _place(Vector2(17.0, -37))
	hold(-1)
	check(await until(func() -> bool: return not player().is_on_floor(), 120), "silk gate: off the catch shelf to the left %s" % where())
	check(await until(func() -> bool: return player().is_on_floor(), 120) and absf(cell().y + 31.0) < 0.5, "silk gate: a shove onto the catch shelf only costs height, down to the spring shelf %s" % where())
	hold(0)
	await stand_at(6.0)
	check(await play_spring(), "silk gate: and the spring leads straight back up: %s" % failure)

	await respawn_at(3)
	await _fall_into_the_valve(Vector2(46.5, -64))

	await respawn_at(4)
	ctl.set_state(1)
	await _place(Vector2(44.5, -94))
	var rope := rope_near(Vector2(39, -103))
	var before := swaps
	press("move_up")
	hold(-1)
	check(await grab(rope), "lock: a jump into the rope catches it %s" % where())
	check(swaps == before + 1 and ctl.group == 0, "lock: that jump turns amber solid, so the last cyan ledge is gone")
	await jump_off_rope(0)
	check(await until(func() -> bool: return player().is_on_floor(), 300) and cell().y > -95.0 and not player().is_dead, "lock: off the rope you land back in the lock %s" % where())

	await respawn_at(5)
	await _fall_into_the_valve(Vector2(23.5, -118))
	var kite := rope_near(Vector2(34, -166))
	await _place(Vector2(17.0, -153))
	await until(func() -> bool: return rope_tip(kite).x < 19.0, 600)
	press("move_up")
	await grab(kite)
	await physics_frames(30)
	await jump_off_rope(0)
	check(await until(func() -> bool: return player().is_on_floor(), 400) and not player().is_dead, "kite: a fall off the rope lands alive %s" % where())
	check(cell().y >= -153.5 and cell().y <= -103.5, "kite: the fall ends in the thermal, on the storm deck or on the spring ledge %s" % where())
	hold(1)
	check(await until(func() -> bool: return player().is_on_floor() and cell().y <= -117.5, 300), "kite: from the spring ledge the springs lead back to the storm deck %s" % where())
	hold(0)

	await respawn_at(6)
	await _fall_into_the_valve(Vector2(49.5, -182))
	ctl.set_state(1)
	await _place(Vector2(30.5, -191))
	check(player().is_on_floor(), "two lids: standing on the cyan lid %s" % where())
	press("move_up")
	hold(-1)
	await until(func() -> bool: return cell().y < -192.0 and player().is_on_wall_only(), 120)
	hold(1)
	await physics_frames(3)
	hold(0)
	await until(func() -> bool: return player().velocity.y > -150.0, 120)
	release("move_up")
	check(await glide(20.0, -201, 14.0, 29.4), "two lids: from the cyan lid a jump and a wall jump still get out %s" % where())

	await release_inputs()
	await wait_for_the_respawn()
	ctl.set_state(1)
	await _place(Vector2(31.5, -191))
	press("move_up")
	await physics_frames(10)
	release("move_up")
	check(await until_dead(400), "two lids: without the wall jump the amber lid sends you down onto the spikes")
	await wait_for_the_respawn()
	await release_inputs()


## the thermal needs the gust, and the last swing only reaches the summit in a lull
func test_the_wind_is_needed() -> void:
	await begin()
	await respawn_at(5)
	var zone := wind_near(Vector2(12, -135))
	await _place(Vector2(14.6, -125))
	if ctl.group != 1:
		ctl.set_state(1)
	await physics_frames(3)
	check(await until(func() -> bool: return zone.signed_envelope(Engine.get_physics_frames()) == 0.0 and zone.signed_envelope(Engine.get_physics_frames() + 60) == 0.0, 400), "thermal: a lull comes")
	press("move_up")
	hold(-1)
	await until(func() -> bool: return player().velocity.y > 0.0, 120)
	release("move_up")
	check(await until(func() -> bool: return player().is_on_floor(), 300) and absf(cell().y + 118.0) < 0.5, "thermal: a jump in the lull falls back to the deck %s" % where())

	await respawn_at(7)
	_close_the_exit()
	var gust := wind_near(Vector2(37, -223))
	var reach := {}
	for blowing in [true, false]:
		await _place(Vector2(27.0, -209))
		var wanted := func() -> bool:
			var now := Engine.get_physics_frames()
			if blowing:
				return gust.signed_envelope(now) > 0.99 and gust.signed_envelope(now + 40) > 0.5
			return gust.signed_envelope(now) < 0.01 and gust.signed_envelope(now + 90) < 0.01
		check(await until(wanted, 400), "summit: %s" % ("a gust" if blowing else "a lull"))
		await shoot(hook_point_body())
		var furthest := -INF
		for i in 150:
			await step()
			if level.is_completed():
				break
			if cell().y < -223.5:
				furthest = maxf(furthest, cell().x)
		await let_go()
		reach[blowing] = furthest
		metric("summit_swing_reach_%s" % ("gust" if blowing else "lull"), snappedf(furthest, 0.1))
		await _dead_and_back()
	check(reach[true] + 0.44 < 47.0, "summit: hooked in a gust, the swing never carries over the summit ledge (furthest %.1f)" % reach[true])
	check(reach[false] - 0.44 > 47.0, "summit: hooked in a lull, the swing carries right over it (furthest %.1f)" % reach[false])


func test_margins_of_the_hardest_moves() -> void:
	await begin()
	await respawn_at(6)
	await stand_at(39.0)
	await set_colour(1)
	await stand_at(41.0)
	await run_to(36.8, -1, 120)
	press("move_up")
	var window := 0
	for i in 150:
		await physics_frames(1)
		hold(-1 if cell().x > 31.0 else 0)
		if cell().y < -191.0 and cell().y > -195.9 and player().velocity.y < 0.0:
			window += 1
		if player().velocity.y >= 0.0 and cell().y < -190.0:
			break
	await release_inputs()
	metric("two_lids_wall_jump_window_ticks", window)
	check(window >= 12, "two lids: the wall jump has at least 12 ticks between the lids (%d)" % window)
	await _dead_and_back()

	await respawn_at(7)
	_close_the_exit()
	var gust := wind_near(Vector2(37, -223))
	var latest := -1
	for delay in [0, 15, 30, 45, 60]:
		await _place(Vector2(27.0, -209))
		await until(lull_starts.bind(gust), 400)
		await physics_frames(delay)
		if await swing_over_the_summit():
			latest = delay
		await release_inputs()
		await _dead_and_back()
	metric("summit_hook_latest_delay_into_the_lull_ticks", latest)
	check(latest >= 15, "summit: the hook still works a quarter second into the lull (latest %d ticks)" % latest)


func test_the_kite_hangs_over_the_ledge_long_enough() -> void:
	await begin()
	await respawn_at(5)
	var kite := rope_near(Vector2(34, -166))
	var kite_zone := wind_near(Vector2(32, -159))
	var over := 0
	for i in kite_zone._cycle_ticks * 3:
		await physics_frames(1)
		var tip := rope_tip(kite)
		if tip.x < 19.5 and tip.y < -155.0:
			over += 1
	over = roundi(over / 3.0)
	metric("kite_tip_over_the_ledge_ticks_per_cycle", over)
	check(over >= 20, "kite: the rope hangs over the ledge for at least a third of a second a cycle (%d ticks)" % over)


func test_frame_cost_of_the_busiest_screen() -> void:
	await begin()
	var screens := [[3, "weathervane"], [2, "silk_gate"], [5, "kite"], [7, "summit"]]
	var worst := 0.0
	var worst_name := ""
	for screen: Array in screens:
		await respawn_at(screen[0])
		await physics_frames(30)
		var start := Time.get_ticks_usec()
		await physics_frames(240)
		var per_tick := float(Time.get_ticks_usec() - start) / 240.0 / 1000.0
		metric("%s_ms_per_tick" % screen[1], snappedf(per_tick, 0.01))
		if per_tick > worst:
			worst = per_tick
			worst_name = screen[1]
	metric("busiest_screen_ms_per_tick", snappedf(worst, 0.01))
	check(worst < 8.0, "the busiest screen (%s) stays under 8 ms a tick (%.2f)" % [worst_name, worst])


func winds() -> Array:
	return level.get_children().filter(func(node: Node) -> bool: return node is WindZone)


func _sample_world(zones: Array) -> Dictionary:
	var sample := {"spiders": {}}
	sample["wind_base"] = zones[0]._base
	var youngest := 1 << 30
	for spider: Spider in spiders():
		sample["spiders"][spider.home] = {"mode": spider.mode_name(), "tick": spider._tick}
		youngest = mini(youngest, spider._tick)
	sample["spider_born"] = Engine.get_physics_frames() - youngest
	for zone: WindZone in zones:
		var envelope := PackedFloat32Array()
		for k in range(0, 600, 5):
			envelope.append(snappedf(zone.signed_envelope(zone._base + k), 0.001))
		sample["wind %s" % (zone.global_position / T)] = envelope
	return sample
