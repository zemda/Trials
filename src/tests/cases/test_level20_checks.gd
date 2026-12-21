extends "res://tests/routes/level20_route.gd"
## Level 20 "Eclipse": the build of the level, safe respawns, and what each set piece refuses.

const EXIT_CELL := Vector2(66.5, 57.5)
const COUNTS := {"Lantern": 9, "MothSwarm": 1, "Cog": 3, "Vent": 6, "GravityWell": 1, "Shade": 1, "Quiller": 3,
		"NullShroud": 1, "Tide": 1}


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 20", "the level is named Level 20")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINTS.size(), "the level has %d checkpoints" % CHECKPOINTS.size())
	for cell_at in CHECKPOINTS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	for checkpoint in checkpoints():
		check(checkpoint.global_position.y >= 162.0 * T, "no checkpoint above the belfry's foot (%s)" % checkpoint.name)
	var abilities := player().abilities
	for id in [&"dash", &"glide", &"slam", &"recall", &"ward"]:
		check(abilities.has(id), "the player starts with %s" % id)
	check(level.get_node("Background").map_theme == ThemeFiles.named("eclipse"), "the eclipse scenery")
	for type: String in COUNTS:
		var found := level.find_children("*", type, true, false).size()
		check(found == COUNTS[type], "%d of %s (%d)" % [COUNTS[type], type, found])


func test_layout() -> void:
	var layout := LevelLayout.read(level_path)
	check(not layout.overlaps_solid(Rect2(Vector2(-7.0, -28.0) + layout.spawn, Vector2(14.0, 31.0))), "the player spawns in the open")
	check(layout.exits.size() == 1, "one exit")
	for checkpoint in layout.checkpoints:
		var base: Vector2 = checkpoint.base
		check(layout.is_solid(base + Vector2(0.0, 4.0)) and not layout.is_solid(base - Vector2(0.0, 4.0)), "%s stands on a tile" % checkpoint.name)
		check(not layout.overlaps_solid(Rect2(Vector2(-7.0, -28.0) + checkpoint.origin, Vector2(14.0, 31.0))), "%s respawns in the open" % checkpoint.name)


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(5.0))
		check(deaths == 0, "standing 5 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)


func test_the_tide_drowns_a_wait() -> void:
	await begin()
	await respawn_at(3)
	await wait(ticks(12.0))
	check(deaths > 0, "standing 12 s at the third checkpoint drowns")


func test_the_relay_cannot_be_skipped() -> void:
	await begin()
	await stand_at(4.6)
	var first: Array = FLIGHT_ONE[0]
	var second: Array = FLIGHT_ONE[1]
	check(await relay(first[0] + Vector2(0.5, 1.0), first[1]), "the first lantern carries: %s" % failure)
	await hop_boards(second[1])
	await until(func() -> bool: return deaths > 0, 180)
	check(deaths > 0, "the boards of an unlit lantern drop the player (%s)" % where())


func test_the_swarm_takes_the_first_light() -> void:
	await begin()
	await respawn_at(1)
	check(await play_turn() and await play_flight(FLIGHT_TWO) and await hop_boards(LOFT), "up to the loft: %s" % failure)
	if await stand_at(50.0) and await light(lantern_at(Vector2(59.5, 394))):
		await play_chimney()
	await until(func() -> bool: return deaths > 0, 600)
	check(deaths > 0, "with the far lantern lit first the swarm gets the player (%s)" % where())


func test_the_pocket_needs_the_slam() -> void:
	await begin()
	await respawn_at(3)
	var crusher := crusher_at(Vector2(25, 366))
	await stand_at(27.4)
	await until(returning(crusher), 600)
	hold(-1)
	await until(func() -> bool: return cell().x < 23.3, 120)
	hold(0)
	await until(func() -> bool: return player().is_on_floor() and cell().y > 372.0, 120)
	await wait(30)
	var plate := nearest("SwitchPlate", Vector2(22.5, 376)) as SwitchPlate
	check(not plate.is_on(), "dropping in without a slam leaves the heavy plate up")


func test_the_pocket_needs_the_recall() -> void:
	await begin()
	await respawn_at(3)
	check(await play_pocket_crusher(), "into the pocket: %s" % failure)
	for way in [Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
		await jump()
		await dash(way.x, way.y)
		await wait(ticks(1.0))
	check(deaths > 0 or cell().y > 371.0, "without a recall the sealed pocket keeps the player (%s)" % where())


func test_the_fallen_crusher_blocks_the_recall() -> void:
	var crusher_down := false
	var recalled := true
	for delay in range(40, 200, 8):
		await begin()
		await respawn_at(3)
		var crusher := crusher_at(Vector2(25, 366))
		if not await play_pocket_crusher(delay) or deaths > 0:
			continue
		if not await until(func() -> bool: return crusher.state == Crusher.State.REST, 50):
			continue
		crusher_down = true
		recalled = await recall_now()
		break
	check(crusher_down, "the crusher can come down within a second of the drop")
	check(not recalled and cell().y > 371.0, "a recall onto the rim under the fallen crusher fizzles in the pocket (%s)" % where())


func test_the_nave_needs_the_jump() -> void:
	await begin()
	await respawn_at(5)
	check(await play_climb_to_the_nave() and await play_first_crusher(), "into the nave: %s" % failure)
	await run_to(36.0, -1)
	await until(func() -> bool: return deaths > 0, 120)
	check(deaths > 0, "walking the glass without the jump puts the shade on its spikes (%s)" % where())


func test_the_hatch_needs_the_ward() -> void:
	await begin()
	await respawn_at(8)
	var hatch := nearest("SwitchBarrier", Vector2(47.5, 105)) as SwitchBarrier
	check(await play_belfry(), "up the belfry: %s" % failure)
	check(not await play_bolt_face(FACE_LEAD, 0.0) and failure.begins_with("the hatch stayed shut"),
			"on the ledge, without turning the archer's bolt, the hatch stays shut (%s)" % failure)
	check(landed_on(108.0, 39.0, 46.0), "the player still stands on the ledge (%s)" % where())
	await shoot((nearest("SwitchTarget", Vector2(33.5, 106)) as Node2D).global_position)
	await wait(60)
	await let_go()
	check(not hatch.is_open(), "hooking the target from the ledge does not open the hatch")


## puts the player on the ground at a cell in room 10, past the rooms the route plays first
func stand_in_the_crown(cell_at: Vector2) -> void:
	await begin()
	await respawn_at(8)
	await set_down_at(cell_at)


func test_the_ledge_needs_the_crystal() -> void:
	await stand_in_the_crown(Vector2(20.5, 67))
	check(await play_crystal(), "with the crystal the dash reaches the ledge: %s" % failure)
	await stand_in_the_crown(Vector2(20.5, 67))
	nearest("DashCrystal", Vector2(20.5, 59.5)).queue_free()
	await stand_at(17.5)
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await dash_through(1, -1)
	await wait(CRYSTAL_DELAY)
	await dash_through(0, -1)
	check(not await steer_to(25.5, 55.0, 23.5, 28.5), "without the crystal the ledge is out of reach (%s)" % where())


func test_the_exit_needs_the_glide() -> void:
	await stand_in_the_crown(Vector2(25.5, 55))
	check(await play_crown(), "with the glide the exit is reached: %s" % failure)
	if level.is_completed():
		await SceneChanger.scene_loaded
	await stand_in_the_crown(Vector2(35.5, 49))
	await run_and_jump_at(CROWN_TAKEOFF, 1)
	hold(1)
	await until(func() -> bool: return not player().is_on_floor(), 30)
	await until(func() -> bool: return deaths > 0 or player().is_on_floor(), 300)
	check(not level.is_completed() and (deaths > 0 or cell().y > 60.0), "a plain jump falls short of the altar (%s)" % where())


func test_the_veil_stops_the_dash() -> void:
	await stand_in_the_crown(Vector2(30.5, 80))
	check(player().abilities.is_suppressed(), "inside the veil the abilities are out")
	await dash(1, 0)
	await wait(3)
	check(state() != &"DASH", "a dash pressed in the veil does nothing (%s)" % state())
