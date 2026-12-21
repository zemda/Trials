extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const LEDGE := Vector2(0.0, -7000.0)


func _ledge(level: Node) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(400.0, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = LEDGE + Vector2(0.0, 16.0)


func _tide(level: Node, origin_y: float, props: Dictionary = {}) -> Tide:
	var tide: Tide = load("res://nodes/environment/hazards/tide/Tide.tscn").instantiate()
	for key in props:
		tide.set(key, props[key])
	tide.position = Vector2(0.0, origin_y)
	level.add_child(tide)
	await physics_frames(2)
	return tide


func _to_ledge() -> void:
	player().global_position = LEDGE
	player().velocity = Vector2.ZERO
	await physics_frames(20)


func _count_deaths() -> Array:
	var deaths := [0]
	player().player_death.connect(func() -> void: deaths[0] += 1)
	return deaths


func _frames_until_death(deaths: Array, limit: int) -> int:
	var before: int = deaths[0]
	for tick in limit:
		await get_tree().physics_frame
		if deaths[0] > before:
			return tick + 1
	return -1


func test_it_waits_for_the_start_line_then_rises_at_speed_and_stops() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	var origin := LEDGE.y + 400.0
	var tide := await _tide(level, origin, {"start_height": LEDGE.y + 50.0, "speed": 120.0, "stop_height": origin - 300.0})
	await physics_frames(60)
	check(not tide.is_running(), "the tide is idle below the start line")
	check(not tide.visible, "the tide is hidden before it starts")
	check_near(tide.surface_y(), origin, 0.0001, "the surface does not move before the start line")

	var started := [0]
	tide.started.connect(func() -> void: started[0] += 1)
	await _to_ledge()
	check(started[0] == 1, "crossing the start line starts the tide once (%d)" % started[0])
	check(tide.visible, "the tide is visible once started")

	var ticks := 30
	var from := tide.surface_y()
	await physics_frames(ticks)
	var rose := from - tide.surface_y()
	var expected := 120.0 * ticks / Engine.physics_ticks_per_second
	metric("tide_rise_px_over_%d_ticks" % ticks, rose)
	check_near(rose, expected, 0.01, "the surface rises exactly speed * time")

	await physics_frames(120)
	check_near(tide.surface_y(), origin - 300.0, 0.0001, "the surface stops at stop_height")
	await physics_frames(60)
	check_near(tide.surface_y(), origin - 300.0, 0.0001, "and stays there")


func test_it_kills_exactly_when_the_surface_reaches_the_feet() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	await _to_ledge()
	var feet := player().global_position.y
	var deaths := _count_deaths()

	var safe := await _tide(level, feet + 200.0, {"start_on_ready": true, "speed": 300.0, "stop_height": feet + 1.0})
	await physics_frames(120)
	check_near(safe.surface_y(), feet + 1.0, 0.0001, "the surface rests 1 px below the feet")
	check(deaths[0] == 0, "no death with the surface 1 px below the feet")
	safe.queue_free()
	await physics_frames(2)

	var lethal := await _tide(level, feet + 200.0, {"start_on_ready": true, "speed": 300.0, "stop_height": feet})
	var ticks := await _frames_until_death(deaths, 120)
	metric("tide_kill_ticks", ticks)
	check(ticks > 0, "the surface reaching the feet kills")
	await physics_frames(30)
	check(deaths[0] == 1, "exactly one death (%d)" % deaths[0])
	lethal.queue_free()
