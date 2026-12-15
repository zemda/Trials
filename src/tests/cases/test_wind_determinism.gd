extends WindTest


func _run() -> Array:
	await arena_begin()
	floor_box()
	big_zone(Vector2.RIGHT, 1.0, {"pattern": WindZone.Pattern.GUST, "on_time": 0.7, "off_time": 0.5, "ramp": 0.2})
	await physics_frames(2)
	var jump := await jump_once()
	var trace: Array = [jump.dx, jump.rise, jump.ticks, jump.land_y, player().global_position, player().velocity]
	await arena_end()
	return trace


func test_same_inputs_same_positions() -> void:
	var first := await _run()
	var second := await _run()
	metric("dx", snappedf(first[0], 0.001))
	check(first[0] != 0.0, "the gust moved the player")
	for i in first.size():
		check(first[i] == second[i], "run entry %d identical" % i)
