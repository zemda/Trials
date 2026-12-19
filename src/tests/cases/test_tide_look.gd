extends TrialsTest
## How the Tide and its gates are drawn: the crest on the kill line, water only where the map is open, the warning, pause and catch cues.

const LEVEL := "res://levels/level01/Level01.tscn"
const LEVEL05 := "res://levels/level05/Level05.tscn"
const TIDE := preload("res://nodes/environment/hazards/tide/Tide.tscn")
const GATE := preload("res://nodes/environment/hazards/tide/TideGate.tscn")
const LEDGE := Vector2(0.0, -7000.0)
const CREST_ROWS := 8
const MASK_LIMIT_MSEC := 150.0
const FRAME_LIMIT_USEC := 200.0


func _ledge(level: Node) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(400.0, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = LEDGE + Vector2(0.0, 16.0)


func _to_ledge() -> void:
	player().global_position = LEDGE
	player().velocity = Vector2.ZERO
	await physics_frames(20)


func _tide(level: Node, origin_y: float, props: Dictionary = {}) -> Tide:
	var tide: Tide = TIDE.instantiate()
	for key in props:
		tide.set(key, props[key])
	tide.position = Vector2(0.0, origin_y)
	level.add_child(tide)
	await physics_frames(2)
	return tide


func _material(tide: Tide) -> ShaderMaterial:
	return tide.get_node("Visual").material


func _wait_alive() -> void:
	for tick in 200:
		await get_tree().physics_frame
		if not player().is_dead and not get_tree().current_scene.is_respawning():
			break


func _seconds(seconds: float) -> void:
	await physics_frames(roundi(seconds * Engine.physics_ticks_per_second))


func test_the_crest_row_sits_on_the_kill_line() -> void:
	var level: Node = await load_level(LEVEL)
	var start: Vector2 = level.get_node("PlayerStartPoint").global_position
	var tide := await _tide(level, start.y + 600.0, {"start_on_ready": true, "speed": 90.0, "max_gap": 400.0})
	var visual: ColorRect = tide.get_node("Visual")
	var material := _material(tide)
	var edge: float = material.get_shader_parameter("edge_offset")
	check_near(visual.position.y + edge, 0.0, 0.0001, "the shader's first crest row starts at the node's origin")
	check(visual.get_parent() == tide and tide.physics_interpolation_mode != Node.PHYSICS_INTERPOLATION_MODE_OFF, "the water is drawn by a child of the interpolated tide")
	for moment in 6:
		await physics_frames(9)
		check_near(tide.global_position.y, tide.surface_y(), 0.0001, "the node sits on the kill line at moment %d" % moment)
	var crest: Image = (material.get_shader_parameter("crest_tex") as Texture2D).get_image()
	crest.decompress()
	check(crest.get_height() % CREST_ROWS == 0, "the crest sheet is whole frames of %d rows" % CREST_ROWS)
	for frame in floori(crest.get_height() / float(CREST_ROWS)):
		var broken := 0
		for x in crest.get_width():
			var pixel := crest.get_pixel(x, frame * CREST_ROWS)
			if pixel.a < 0.99 or pixel.v < 0.99:
				broken += 1
		check(broken == 0, "crest frame %d draws its first row as an unbroken white line (%d gaps)" % [frame, broken])
	var other := await _tide(level, start.y + 700.0)
	check(_material(other) != material, "each tide draws with its own material")
	other.queue_free()


func test_the_water_is_drawn_only_in_open_cells() -> void:
	var level: Node = await load_level(LEVEL05)
	var tide: Tide = level.get_node("Tide")
	var material := _material(tide)
	var mask: Image = (material.get_shader_parameter("solid_mask") as Texture2D).get_image()
	var origin: Vector2 = material.get_shader_parameter("mask_origin")
	var layer: TileMapLayer = level.get_node("Map/base")
	var size := Vector2(layer.tile_set.tile_size)
	var wrong := 0
	var solid := 0
	for y in range(-60, 12):
		for x in range(290, 345):
			var cell := Vector2i(x, y)
			var texel := Vector2i(((layer.map_to_local(cell) - size * 0.5 + layer.global_position - origin) / size).round())
			var marked := mask.get_pixelv(texel).r > 0.5
			var data := layer.get_cell_tile_data(cell)
			var full := data != null and data.get_collision_polygons_count(0) > 0 and data.get_collision_polygon_points(0, 0).size() == 4
			if marked != full:
				wrong += 1
			if marked:
				solid += 1
	check(wrong == 0, "the mask matches the map around the Tide's shaft (%d cells differ)" % wrong)
	check(solid > 500, "and the shaft walls are in it (%d solid cells)" % solid)
	var started := Time.get_ticks_usec()
	for i in 3:
		TideMask.bake(level, _material(tide))
	var msec := (Time.get_ticks_usec() - started) / 3000.0
	metric("tide_mask_build_ms", snappedf(msec, 0.01))
	check(msec < MASK_LIMIT_MSEC, "building Level 5's mask stays cheap (%.1f ms)" % msec)


func test_the_crest_warns_pauses_and_surges() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	await _to_ledge()
	var feet := player().global_position.y
	var tide := await _tide(level, feet + 420.0, {"start_on_ready": true, "speed": 120.0, "stop_height": feet + 20.0})
	await physics_frames(20)
	check(tide.surface_y() - feet > 300.0, "the surface starts far below")
	check(tide.visual.alert < 0.05, "far below, the crest is quiet (%.2f)" % tide.visual.alert)
	check(tide.visual.calm < 0.05, "and it is not held while rising (%.2f)" % tide.visual.calm)
	for tick in 300:
		await get_tree().physics_frame
		if tide.surface_y() - feet < 40.0:
			break
	check(tide.visual.alert > 0.6, "close under the feet, the crest churns (%.2f at %.0f px)" % [tide.visual.alert, tide.surface_y() - feet])
	await _seconds(0.6)
	check(tide.visual.calm > 0.9, "resting at its stop line, the crest is held (%.2f)" % tide.visual.calm)
	check(not player().is_dead, "and the player is still alive")
	tide.queue_free()
	await physics_frames(2)

	var paused := await _tide(level, feet + 300.0, {"start_on_ready": true, "speed": 40.0})
	paused.pause_for(1.0)
	await _seconds(0.5)
	check(paused.visual.calm > 0.9, "a pause holds the crest (%.2f)" % paused.visual.calm)
	check(float(_material(paused).get_shader_parameter("crest_frame")) == float(TideVisual.CHURN_FRAMES), "with the calm crest frame")
	var surged := 0.0
	for tick in 60:
		await get_tree().physics_frame
		surged = maxf(surged, paused.visual.surge)
	check(surged > 0.8, "the restart surges (%.2f)" % surged)
	await _seconds(1.0)
	check(paused.visual.calm < 0.05 and paused.visual.surge < 0.05, "then the crest churns again (calm %.2f, surge %.2f)" % [paused.visual.calm, paused.visual.surge])


func test_a_catch_splashes_and_leaves_nothing_behind() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	await _to_ledge()
	var feet := player().global_position.y
	var tide := await _tide(level, feet + 60.0, {"start_on_ready": true, "speed": 120.0})
	var nodes := get_tree().get_node_count()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var died := [false]
	player().player_death.connect(func() -> void: died[0] = true, CONNECT_ONE_SHOT)
	for tick in 120:
		await get_tree().physics_frame
		if died[0]:
			break
	check(died[0], "the tide catches the player")
	await get_tree().process_frame
	check(tide.visual.catch_time >= 0.0, "a catch starts the splash")
	check(absf(tide.visual.catch_sprite.global_position.y + tide.visual.catch_sprite.texture.get_height() - 1.0 - floorf(feet)) <= 1.0, "the splash stands on the caught feet (%.1f vs %.1f)" % [tide.visual.catch_sprite.global_position.y, feet])
	await _wait_alive()
	await _seconds(1.5)
	check(tide.visual.catch_time < 0.0, "the splash has finished")
	check(get_tree().get_node_count() == nodes, "no nodes are left behind (%d vs %d)" % [get_tree().get_node_count(), nodes])
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans, "and no orphans")
	await load_level(LEVEL)
	check(get_tree().get_nodes_in_group("tide").is_empty(), "reloading the level frees the tide")


func test_a_gate_shows_armed_draining_and_spent() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	var tide := await _tide(level, LEDGE.y + 300.0, {"start_height": LEDGE.y + 50.0, "speed": 40.0})
	var gate: TideGate = GATE.instantiate()
	gate.mode = TideGate.Mode.PAUSE
	gate.value = 1.0
	gate.position = LEDGE + Vector2(60.0, -32.0)
	level.add_child(gate)
	await physics_frames(3)
	var post: Sprite2D = gate.get_node("Post")
	var fill: Sprite2D = gate.get_node("Post/Fill")
	var full := fill.texture.get_height()
	check_near(post.global_position.y, LEDGE.y, 0.5, "the gauge stands on the ledge")
	check(fill.visible and int(fill.region_rect.size.y) == full, "an armed gate shows a full gauge")
	await _to_ledge()
	player().global_position = gate.global_position + Vector2(0.0, 31.0)
	await physics_frames(3)
	check(gate.is_used() and tide.pause_left > 0.0, "walking through the gate pauses the tide")
	await _seconds(0.5)
	var half := int(fill.region_rect.size.y)
	check(half > full * 0.3 and half < full * 0.7, "the gauge drains with the pause (%d of %d)" % [half, full])
	await _seconds(0.7)
	check(not fill.visible, "a spent gate shows an empty gauge")
	player().die()
	await _wait_alive()
	await physics_frames(2)
	check(fill.visible and int(fill.region_rect.size.y) == full, "a death arms the gate again")


func test_drawing_costs_little_per_frame() -> void:
	var level: Node = await load_level(LEVEL05)
	var tide: Tide = level.get_node("Tide")
	tide.start()
	await physics_frames(5)
	var usec := INF
	for attempt in 4:
		var started := Time.get_ticks_usec()
		for i in 75:
			tide.visual.advance(1.0 / 60.0)
		usec = minf(usec, (Time.get_ticks_usec() - started) / 75.0)
	metric("tide_visual_update_usec", snappedf(usec, 0.1))
	check(usec < FRAME_LIMIT_USEC, "updating the water's look each frame is cheap (%.1f us)" % usec)


func _look_after(tide: Tide, rate: int, seconds: float) -> Dictionary:
	tide.visual.reset()
	for frame in roundi(seconds * rate):
		tide.visual.advance(1.0 / rate)
	var material := _material(tide)
	return {
		"scroll": material.get_shader_parameter("scroll"),
		"rise": material.get_shader_parameter("rise"),
		"crest_frame": material.get_shader_parameter("crest_frame"),
		"alert": tide.visual.alert,
		"calm": tide.visual.calm,
	}


func test_the_water_moves_the_same_at_every_refresh_rate() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	await _to_ledge()
	var feet := player().global_position.y
	var tide := await _tide(level, feet + 90.0, {"start_on_ready": true, "speed": 0.001})
	tide.visual.set_process(false)
	var reference := _look_after(tide, 60, 2.5)
	for rate in [120, 144, 240]:
		var look := _look_after(tide, rate, 2.5)
		var scroll: Vector3 = look["scroll"] - reference["scroll"]
		check(absf(scroll.x) <= 1.0 and absf(scroll.y) <= 1.0 and absf(scroll.z) <= 1.0, "the crest scrolls the same at %d Hz (%s vs %s)" % [rate, look["scroll"], reference["scroll"]])
		check((look["rise"] - reference["rise"]).length() <= 1.5, "bubbles rise the same at %d Hz" % rate)
		check_near(look["alert"], reference["alert"], 0.02, "the warning builds the same at %d Hz" % rate)
	check(reference["alert"] > 0.3, "the test runs with the warning partly up (%.2f)" % reference["alert"])
