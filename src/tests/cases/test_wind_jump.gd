extends WindTest

const SIDE_PX_PER_STRENGTH := 120.0


func _jump_in(dir: Vector2, strength: float) -> Dictionary:
	await arena_begin()
	floor_box()
	if strength > 0.0:
		big_zone(dir, strength)
	await physics_frames(2)
	var result := await jump_once()
	await arena_end()
	return result


func test_sideways_displacement() -> void:
	var calm := await _jump_in(Vector2.RIGHT, 0.0)
	metric("calm_rise", snappedf(calm.rise, 0.1))
	metric("calm_ticks", calm.ticks)
	check_near(calm.dx, 0.0, 0.01, "a calm jump stays straight")
	for dir in [Vector2.RIGHT, Vector2.LEFT]:
		for strength in [0.5, 1.0, 1.5]:
			var r := await _jump_in(dir, strength)
			metric("side_%s_%.1f" % [dir, strength], "dx=%.1f rise=%.1f" % [r.dx, r.rise])
			check_near(r.dx, dir.x * SIDE_PX_PER_STRENGTH * strength, 4.0, "sideways shift %s at strength %.1f" % [dir, strength])
			check_near(r.rise, calm.rise, 0.5, "crosswind leaves the jump height alone")
