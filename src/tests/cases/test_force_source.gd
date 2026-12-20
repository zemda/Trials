extends WindTest


class Pull:
	extends ForceSource

	func force_at(_point: Vector2, _frame: int) -> Vector2:
		return Vector2(WindZone.BASE_ACCEL, 0.0)


func test_any_force_source_pushes_a_jump_like_wind_does() -> void:
	await arena_begin()
	floor_box()
	var pull := Pull.new()
	level.add_child(pull)
	_nodes.append(pull)
	await physics_frames(2)
	check(ForceSource.any() and not WindZone.any(), "the source is registered as a force, not as wind")
	var jump := await jump_once()
	check_near(jump.dx, 120.0, 4.0, "a jump is shifted as by wind of strength 1.0")
	await arena_end()
	check(not ForceSource.any(), "a freed source is forgotten")
