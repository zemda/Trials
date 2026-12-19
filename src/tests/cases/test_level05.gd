extends "res://tests/routes/level05_route.gd"
## Level 5 "Breach": the route clears it, then each leg from its checkpoint and the rooms' own rules.


func test_route_clears_the_level() -> void:
	await begin()
	check(Engine.get_physics_frames() - entered_at < START_TICKS, "the graphs are ready before the run starts (%d ticks)" % (Engine.get_physics_frames() - entered_at))
	await check_play()


func test_lockout_the_wisp_rams_the_door_open() -> void:
	await check_leg_alone(0)


func test_kennel_outrun_the_pack() -> void:
	await check_leg_alone(1)


func test_demolition_the_assassin_opens_the_floor() -> void:
	await check_leg_alone(2)


func test_press_ride_the_crushers() -> void:
	await check_leg_alone(4)


func test_clockwork_jump_the_blades() -> void:
	await check_leg_alone(5)


func test_rising_spring_up_ahead_of_the_tide() -> void:
	await check_leg_alone(6)
	check(level.get_node("Tide").is_running(), "the tide is rising")


func test_skyhooks_long_ropes_over_the_flood() -> void:
	await check_leg_alone(8)


func test_spider_islands_into_the_exit() -> void:
	await check_leg_alone(9)


## the shelf over the gallery: walk off the pit edge onto the spring, up past the spiders, drop beyond the crushers
func _play_gallery_high() -> bool:
	if not await run_and_jump_at(165.8, 1):
		return fail("gallery: jump the first pit")
	if not await until_landed(16, 172.0, 182.0, 120):
		return fail("gallery: clear the first pit")
	hold(1)
	if not await until(func() -> bool: return player().velocity.y < -400.0, 120):
		return fail("gallery: the spring launches the player")
	if not await until_landed(5, 187.0, 195.9, 120):
		return fail("gallery: land on the shelf")
	if not await run_and_jump_at(194.8, 1):
		return fail("gallery: jump the first shelf trench")
	if not await until_landed(5, 201.0, 208.9, 120):
		return fail("gallery: clear the first shelf trench")
	if not await run_and_jump_at(207.8, 1):
		return fail("gallery: jump the second shelf trench")
	if not await until_landed(5, 214.0, 224.9, 120):
		return fail("gallery: clear the second shelf trench")
	if not await until_landed(16, 225.0, 232.0, 200):
		return fail("gallery: drop back to the low road")
	return await run_to(229.0, 1)


func test_gallery_low_road_and_the_spring_shortcut() -> void:
	await begin()
	await respawn_at(3)
	var started := Engine.get_physics_frames()
	check(await play_gallery_low(), "the gallery low road is played through: %s" % failure)
	check(deaths == 0, "no deaths on the low road (%d)" % deaths)
	var low := seconds(Engine.get_physics_frames() - started)
	await release_inputs()
	await begin()
	await respawn_at(3)
	started = Engine.get_physics_frames()
	check(await _play_gallery_high(), "the gallery shelf is played through: %s" % failure)
	check(deaths == 0, "no deaths on the shelf (%d)" % deaths)
	var high := seconds(Engine.get_physics_frames() - started)
	check(high < low - 1.0, "the shelf is faster than the low road (%.2f vs %.2f s)" % [high, low])
	metric("gallery_low_seconds", low)
	metric("gallery_high_seconds", high)


## the fast ending of the breach: run into the long tilted spring, fly over the crusher and brake onto the ledge
func _play_breach_spring() -> bool:
	if not await run_and_jump_at(304.6, 1):
		return fail("breach: jump the hole")
	if not await until_landed(-81, 313.0, 317.9, 120):
		return fail("breach: clear the hole before the spring")
	return await spring_hop(318.0, 332.0, -92)


func test_breach_crusher_ride_and_the_spring_shortcut() -> void:
	await begin()
	await respawn_at(7)
	var started := Engine.get_physics_frames()
	check(await play_breach_climb() and await play_breach_crusher(), "the breach is played through on the crusher: %s" % failure)
	check(deaths == 0, "no deaths on the crusher route (%d)" % deaths)
	var safe := seconds(Engine.get_physics_frames() - started)
	await release_inputs()
	await begin()
	await respawn_at(7)
	started = Engine.get_physics_frames()
	check(await play_breach_climb() and await _play_breach_spring(), "the breach is played through on the tilted spring: %s" % failure)
	check(deaths == 0, "no deaths on the spring route (%d)" % deaths)
	var fast := seconds(Engine.get_physics_frames() - started)
	check(fast < safe - 1.0, "the tilted spring is faster than the crusher (%.2f vs %.2f s)" % [fast, safe])
	metric("breach_crusher_seconds", safe)
	metric("breach_spring_seconds", fast)


## waits at the edge until the Assassin has crossed the cracked floor below
func _wait_for_the_assassin_below() -> bool:
	if not await run_to(149.3, 1, 300):
		return false
	await stop()
	return await until(func() -> bool: return pit_assassin() != null and pit_assassin().global_position.x < 151.5 * T, 300)


func _demolition_from(spot: float) -> void:
	await begin()
	await respawn_at(2)
	if spot > 158.0:
		await run_and_jump_at(149.4, 1, 300)
	else:
		check(await _wait_for_the_assassin_below(), "the Assassin crosses the cracked floor to the edge %s" % where())
		await hop_to(maxf(spot, 150.9))
	check(await until_landed(3, 150.0, 162.0, 120), "drops onto the cracked floor %s" % where())
	await stop()
	var floor_blocks := demolition_floor()
	var blast_x := [0.0]
	var opened := func() -> bool:
		if pit_assassin() != null:
			blast_x[0] = pit_assassin().global_position.x / T
		return blocks_left(floor_blocks) < floor_blocks.size()
	check(await until(opened, 600), "the Assassin blows the floor open (player at %s)" % where())
	check(absf(blast_x[0] - spot) < 2.5, "the blast is where the player stands (at %.1f, player went to %.1f)" % [blast_x[0], spot])
	var top := demolition_holes(3)
	var bottom := demolition_holes(4)
	check(top.size() >= 4 and bottom.size() >= 2, "the hole is wide enough to fall through (rows 3/4: %s / %s)" % [top, bottom])
	check(await fall_through_the_hole(), "falls through into the gallery %s" % where())
	check(deaths == 0, "nobody dies in the demolition (%d)" % deaths)


func test_demolition_opens_from_the_left_wall() -> void:
	await _demolition_from(150.4)


func test_demolition_opens_from_the_middle() -> void:
	await _demolition_from(154.0)


func test_demolition_opens_from_the_ledge() -> void:
	await _demolition_from(161.3)


func test_demolition_a_hop_at_the_blast_throws_you_out_and_back_down() -> void:
	await begin()
	await respawn_at(2)
	await run_and_jump_at(149.4, 1, 300)
	var floor_blocks := demolition_floor()
	var highest := 99.0
	var thrown := false
	for i in 600:
		await physics_frames(1)
		highest = minf(highest, cell().y)
		thrown = blocks_left(floor_blocks) < floor_blocks.size() and not player()._is_in_knockback and player().velocity.y > 0.0
		if thrown or deaths > 0:
			break
	release("move_up")
	check(thrown, "the Assassin blows the floor open while the player keeps hopping %s" % where())
	check(highest < -3.0, "staging: the blast throws the hopping player above the rim of the pit (highest row %.2f)" % highest)
	check(await fall_through_the_hole(), "walks back over the hole and falls into the gallery %s" % where())
	check(deaths == 0, "nobody dies (%d)" % deaths)


func test_demolition_the_rims_above_the_pit_lead_back_down() -> void:
	await begin()
	await respawn_at(2)
	check(await play_demolition(), "the demolition is played through: %s" % failure)
	for spot: Vector2 in [Vector2(164.5, -3.0), Vector2(171.5, -8.0)]:
		hold(0)
		for i in 6:
			player().teleport(Vector2(spot.x * T, spot.y * T - 3.0))
			player().velocity = Vector2.ZERO
			await physics_frames(1)
		check(await until_landed(spot.y, spot.x - 1.0, spot.x + 1.0, 60), "stands on the rim at %s" % spot)
		check(await fall_through_the_hole(), "from the rim at %s back down through the hole %s" % [spot, where()])
	check(deaths == 0, "nobody dies (%d)" % deaths)


func test_demolition_the_assassin_cannot_leave_the_pit() -> void:
	await begin()
	await respawn_at(2)
	await run_to(149.3, 1, 300)
	await stop()
	await physics_frames(ticks(8.0))
	var assassins := all_of("Assasin")
	var floor_blocks := demolition_floor()
	check(assassins.size() == 1 or blocks_left(floor_blocks) < floor_blocks.size(), "the Assassin never blows up with the floor still whole")
	if assassins.size() == 1:
		var at: Vector2 = assassins[0].global_position / T
		check(at.x > 150.0 and at.x < 162.0 and at.y > 0.0, "the Assassin is still in the pit (at %s)" % at.snapped(Vector2(0.1, 0.1)))
	check(deaths == 0, "waiting at the edge is safe (%d)" % deaths)


func test_demolition_the_pit_has_no_way_back_up() -> void:
	await begin()
	await respawn_at(2)
	var pit := pit_assassin()
	if pit != null:
		pit.free()
	await run_to(149.5, 1, 300)
	await until_landed(3, 150.0, 162.0, 120)
	var best := 99.0
	for i in 8:
		hold(-1)
		press("move_up")
		await physics_frames(20)
		release("move_up")
		hold(1)
		await physics_frames(2)
		hold(-1)
		await physics_frames(20)
		best = minf(best, cell().y)
	check(best > -2.0, "jumping off the pit wall never reaches the corridor (highest row %.2f, corridor -3)" % best)


func test_structure() -> void:
	await begin()
	check(level.level_name == "Level 05", "level name (got '%s')" % level.level_name)
	check(level.get_node_or_null("LevelDoneArea") != null, "it has an exit")
	check(checkpoints().size() == leg_count() - 1, "%d checkpoints" % (leg_count() - 1))
	for index in range(1, leg_count()):
		var flag := start_of(index)
		check((flag.global_position + flag.pole_base_offset()).distance_to(leg_from(index) * T) < 12.0, "checkpoint %d is where the route expects it" % index)
	check(level.get_node_or_null("Tide") is Tide, "the tide is a direct child of the level")
	for kind in ["CrackedBlock", "Spring", "Stalactite", "Crusher", "Pendulum", "RailSaw", "Spider", "Hound", "Wisp", "Assasin", "Rope", "TideGate"]:
		check(not all_of(kind).is_empty(), "the level has a %s" % kind)


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await begin()
	for index in range(1, leg_count()):
		await respawn_at(index)
		var spot := player().global_position
		await physics_frames(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(spot) < 8.0, "nothing moves the player off checkpoint %d" % index)
		if index == leg_count() - 1:
			check(level.get_node("Tide").is_running(), "the tide rises again after a death at the last checkpoint")


func test_objects_come_back_after_a_death() -> void:
	await begin()
	var door := [Vector2i(37, -13), Vector2i(37, -14)]
	check(await play_lockout(), "the lockout is played through: %s" % failure)
	check(blocks_left(door) == 0, "the Wisp broke the door")
	var dens: Array = all_of("Hound").map(func(h: Hound) -> Vector2: return h.global_position)
	player().die()
	await wait_for_the_respawn()
	check(blocks_left(door) == 2, "the door is whole again after a death (%d)" % blocks_left(door))
	await respawn_at(1)
	check(await play_kennel(), "the kennel is played through: %s" % failure)
	var awake := all_of("Hound").filter(func(h: Hound) -> bool: return not h.is_asleep()).size()
	check(awake == dens.size(), "the whole pack woke up (%d of %d)" % [awake, dens.size()])
	player().die()
	await wait_for_the_respawn()
	check(all_of("Hound").size() == dens.size(), "the pack is complete again (%d)" % all_of("Hound").size())
	for hound: Hound in all_of("Hound"):
		var home: bool = dens.any(func(den: Vector2) -> bool: return hound.global_position.distance_to(den) < 8.0)
		check(hound.is_asleep() and home, "a hound sleeps in its den again after a death (at %s)" % (hound.global_position / T).round())
	await respawn_at(2)
	check(await play_demolition(), "the demolition is played through: %s" % failure)
	var floor_blocks := demolition_floor()
	player().die()
	await wait_for_the_respawn()
	check(blocks_left(floor_blocks) == floor_blocks.size(), "the cracked floor is whole again (%d)" % blocks_left(floor_blocks))
	check(all_of("Assasin").size() == 1, "the Assassin is back")
	await respawn_at(3)
	var drop: Stalactite = nearest("Stalactite", Vector2(172, 9))
	await run_and_jump_at(165.8, 1)
	check(await until(func() -> bool: return drop.state != Stalactite.State.HANGING, 120), "the first gallery stalactite drops")
	await until(func() -> bool: return drop.state == Stalactite.State.BROKEN, 120)
	player().die()
	await wait_for_the_respawn()
	check(drop.state == Stalactite.State.HANGING and drop.tip().distance_to(drop.global_position + Vector2(0.0, Stalactite.SPRITE_SIZE.y)) < 1.0, "the stalactite hangs again after a death")
	await respawn_at(7)
	check(await play_breach_climb(), "the breach climb is played through: %s" % failure)
	var crusher := await bait_the_crusher()
	check(crusher != null, "the breach crusher slams")
	player().die()
	await wait_for_the_respawn()
	check(crusher != null and crusher.state == Crusher.State.IDLE and crusher.travel == 0.0, "the breach crusher waits at the top again after a death")
