extends WindTest

const ROPE := preload("res://nodes/environment/world/rope/Rope.tscn")
const SHOT := preload("res://nodes/projectile/Projectile.tscn")
const FRAMES := 120


func _scene(with_zones: bool) -> float:
	await arena_begin()
	floor_box()
	if with_zones:
		for i in 6:
			var dir := Vector2.RIGHT.rotated(i * 1.0)
			add_zone(Vector2(-400.0 + i * 160.0, -150.0), Vector2i(12, 20), dir, 1.0, {"pattern": WindZone.Pattern.GUST})
		add_zone(Vector2(0.0, -150.0), Vector2i(60, 20), Vector2.LEFT, 0.5)
	for i in 10:
		var rope: Node2D = ROPE.instantiate()
		level.add_child(rope)
		rope.global_position = ORIGIN + Vector2(-450.0 + i * 100.0, -300.0)
		_nodes.append(rope)
	await place_player(Vector2.ZERO)
	await physics_frames(30)
	var shots: Array[Projectile] = []
	for i in 6:
		var shot: Projectile = SHOT.instantiate()
		level.add_child(shot)
		shot.global_position = ORIGIN + Vector2(-300.0 + i * 120.0, -20.0)
		shot.launch(ORIGIN + Vector2(-100.0 + i * 40.0, -400.0), shot.global_position, 80.0)
		shots.append(shot)
		_nodes.append(shot)
	var start := Time.get_ticks_usec()
	await physics_frames(FRAMES)
	var per_tick := float(Time.get_ticks_usec() - start) / FRAMES
	await arena_end()
	return per_tick


func test_cost_per_tick() -> void:
	var calm := await _scene(false)
	var windy := await _scene(true)
	var calm_b := await _scene(false)
	var windy_b := await _scene(true)
	var base := minf(calm, calm_b)
	var with_wind := minf(windy, windy_b)
	metric("us_per_tick_calm", snappedf(base, 1.0))
	metric("us_per_tick_wind", snappedf(with_wind, 1.0))
	metric("us_per_tick_extra", snappedf(with_wind - base, 1.0))
	check(with_wind - base < 400.0, "wind adds less than 400 us per tick")


func test_wind_at_call_cost() -> void:
	await arena_begin()
	for i in 6:
		add_zone(Vector2(-400.0 + i * 160.0, -150.0), Vector2i(12, 20), Vector2.RIGHT, 1.0, {"pattern": WindZone.Pattern.GUST})
	await physics_frames(2)
	var n := 20000
	var start := Time.get_ticks_usec()
	var sum := Vector2.ZERO
	for i in n:
		sum += WindZone.wind_at(ORIGIN + Vector2(float(i % 900) - 450.0, -150.0))
	var per_call := float(Time.get_ticks_usec() - start) / n
	metric("us_per_wind_at_6_zones", snappedf(per_call, 0.001))
	check(sum != Vector2.INF, "sum computed")
	check(per_call < 20.0, "wind_at stays cheap")
	await arena_end()
