extends "res://tests/routes/level13_route.gd"
## Level 13 "Ossuary": each leg alone from its checkpoint, the margins around the set pieces, the lights, and the whole run.

const EXIT_CELL := Vector2(615.5, -5)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(146.5, 29), Vector2(201.5, 29), Vector2(224.5, 8), Vector2(264.5, 51), Vector2(462.5, 51), Vector2(494.5, 25), Vector2(552.5, 73), Vector2(582.5, -5)]
const LEVEL_FILE := "res://levels/level13/level13.txt"
const FLAME_LIFT := 14.0
const MIN_CLEAR_SECONDS := 151.0


func test_route_clears_the_level() -> void:
	await begin()
	var started := Engine.get_physics_frames()
	await check_play()
	check(retries == 0, "the route needs no retries (%d)" % retries)
	var clear := seconds(Engine.get_physics_frames() - started)
	check(clear >= MIN_CLEAR_SECONDS, "a clean run takes at least %d s (%.1f)" % [MIN_CLEAR_SECONDS, clear])


func test_threshold() -> void:
	await check_leg_alone(0)


func test_gallery() -> void:
	await check_leg_alone(1)


func test_well() -> void:
	await check_leg_alone(2)


func test_pit() -> void:
	await check_leg_alone(3)


func test_press() -> void:
	await check_leg_alone(4)


func test_rotunda() -> void:
	await check_leg_alone(5)


func test_reliquary() -> void:
	await check_leg_alone(6)


func test_tower() -> void:
	await check_leg_alone(7)


func test_candle() -> void:
	await check_leg_alone(8)


func test_margin_relay_shot() -> void:
	var play := func(at: float) -> bool:
		relay_shot_at = at
		return await _threshold()
	var band := await RouteMargin.new(self).band(play, RouteMargin.around(RELAY_SHOT_AT, 4), 0, RELAY_SHOT_AT, "relay_shot_band")
	check(band >= 3, "the relay shot may be taken from any of %d positions in a row" % band)


func test_margin_dash_bay() -> void:
	var play := func(at: int) -> bool:
		dash_at = at
		return await play_dash_bay()
	var band := await RouteMargin.new(self).band(play, range(DASH_AT - 6, DASH_AT + 7), 4, DASH_AT, "dash_bay_band_ticks")
	check(band >= 3, "the dash through the wide press may come at any of %d ticks in a row" % band)


func test_margin_candle_saw() -> void:
	var play := func(tick: int) -> bool:
		candle_tick = tick
		return await cross_the_candles()
	var band := await RouteMargin.new(self).band(play, range(CANDLE_START_TICK - 16, CANDLE_START_TICK + 17, 4), 8, CANDLE_START_TICK, "candle_band_steps")
	check(band >= 3, "the jump over the saw works at any of %d starts of 4 ticks in a row" % band)


func test_the_threshold_needs_its_light() -> void:
	await begin()
	await run_to(24.0, 1)
	hold(1)
	await until(func() -> bool: return deaths > 0 or cell().x > 40.0, 240)
	check(deaths > 0, "a plain run over the threshold gap does not carry the player")


func test_the_candle_needs_its_light() -> void:
	await begin()
	await respawn_at(8)
	await run_to(584.0, 1)
	hold(1)
	await until(func() -> bool: return deaths > 0 or cell().x > 600.0, 360)
	check(deaths > 0, "the lumen span does not carry a player who skips the lantern")


func test_the_shaft_needs_its_shot() -> void:
	await begin()
	await respawn_at(7)
	await play_chimney()
	await run_to(563.5)
	await jump()
	await until(func() -> bool: return cell().x >= 565.0, 60)
	hold(0)
	await slam()
	await until(func() -> bool: return player().velocity.y < -200.0, 120)
	await dash(Vector2i(0, -1))
	await wait(ticks(3.0))
	check(cell().y > 20.0, "the slam and the dash alone do not reach the first door")


func test_the_rotunda_needs_its_relight() -> void:
	await begin()
	await respawn_at(5)
	swings[3].relight = false
	await _rotunda()
	check(deaths > 0 or not player().is_on_floor() or cell().y > 40.0, "skipping the relight drops the player from the first lumen ledge")


func test_the_chimney_needs_its_light() -> void:
	await begin()
	await respawn_at(7)
	await run_to(555.5)
	await jump()
	await wait(8)
	hold(1)
	await wait(ticks(6.0))
	check(cell().y > 60.0, "the unlit chimney does not carry a climber")


func test_the_tower_needs_its_timed_shot() -> void:
	await begin()
	await respawn_at(7)
	await play_chimney()
	await run_to(563.5)
	await light_from_afar(561.5, 27.5)
	await wait(ticks(2.8))
	await jump()
	await until(func() -> bool: return cell().x >= 565.0, 60)
	hold(0)
	await play_shaft_unlit()
	check(cell().y > 20.0, "a shot taken too early is spent before the door")


func test_the_reliquary_needs_its_slam() -> void:
	await begin()
	await respawn_at(6)
	await run_to(509.5)
	await jump()
	await until(func() -> bool: return cell().x >= 514.0, 60)
	await dash(Vector2i(1, 0))
	await wait(ticks(3.0))
	check(not nearest("SwitchPlate", Vector2(512.5, 41.5)).is_on() and cell().y < 30.0, "walking, jumping and dashing leave the patch and the first gate intact")


func test_the_press_bed_needs_a_moving_player() -> void:
	await begin()
	await respawn_at(4)
	await stand_at(264.5)
	await run_to(273.0, 1)
	hold(0)
	await wait(ticks(2.4))
	check(deaths > 0, "waiting on the first lumen span after its lantern burns out drops the player")


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 13", "the level is named Level 13")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	check(abilities.has(PlayerAbilities.DASH) and abilities.has(PlayerAbilities.GLIDE) and abilities.has(PlayerAbilities.SLAM), "the player starts with dash, glide and slam")
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("ossuary"), "the ossuary scenery")


func test_layout_reads() -> void:
	var layout := LevelLayout.read("res://levels/level13/Level13.tscn")
	check(layout.level_name() == "Level13", "the layout reads the level")
	check(layout.checkpoints.size() == CHECKPOINT_CELLS.size(), "the layout finds every checkpoint")


func test_every_lumen_block_is_lit_by_a_lantern() -> void:
	var lines := FileAccess.get_file_as_string(LEVEL_FILE).split("\n")
	var flames: Array[Vector3] = []
	var blocks: Array[Vector2] = []
	var in_map := false
	var row := 0
	var top := 0
	for line in lines:
		if line.begins_with("origin:"):
			top = int(line.split(":")[1].split(",")[1])
		elif line == "map:":
			in_map = true
			row = 0
		elif line == "objects:":
			in_map = false
		elif in_map:
			for x in line.length():
				if line[x] == "u":
					blocks.append(Vector2(x + 0.5, row + top + 0.5) * T)
			row += 1
		elif line.begins_with("@") and "radius=" in line:
			var parts := line.substr(1).split(" ")
			var at := parts[0].split(",")
			var radius := 0.0
			for part in parts:
				if part.begins_with("radius="):
					radius = float(part.substr(7))
			flames.append(Vector3((float(at[0]) + 0.5) * T, (float(at[1]) + 0.5) * T - FLAME_LIFT, radius))
	check(blocks.size() > 0 and flames.size() > 0, "the level has lumen blocks and lanterns")
	var dark := 0
	for block in blocks:
		var lit := false
		for flame in flames:
			if block.distance_to(Vector2(flame.x, flame.y)) <= flame.z:
				lit = true
		if not lit:
			dark += 1
	check(dark == 0, "every lumen block lies within a lantern's reach (%d of %d do not)" % [dark, blocks.size()])


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)
