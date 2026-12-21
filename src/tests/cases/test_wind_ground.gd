extends WindTest


func _walk(dir: Vector2, strength: float, props: Dictionary = {}) -> float:
	await arena_begin()
	floor_box()
	if strength > 0.0:
		big_zone(dir, strength, props)
	await place_player(Vector2.ZERO)
	await physics_frames(20)
	var start := player().global_position.x
	await between_ticks()
	press("move_right")
	await physics_frames(60)
	release("move_right")
	var travelled := player().global_position.x - start
	await arena_end()
	return travelled


func test_walking_with_the_wind_is_faster_and_against_it_slower() -> void:
	var calm := await _walk(Vector2.RIGHT, 0.0)
	var with_wind := await _walk(Vector2.RIGHT, 1.0)
	var against := await _walk(Vector2.LEFT, 1.0)
	metric("walk_calm_px", snappedf(calm, 0.1))
	metric("walk_with_px", snappedf(with_wind, 0.1))
	metric("walk_against_px", snappedf(against, 0.1))
	check(with_wind > calm + 1.0, "walking with the wind goes further (%.1f vs %.1f)" % [with_wind, calm])
	check(against < calm - 1.0, "walking against it goes less far (%.1f vs %.1f)" % [against, calm])
	check(calm - against < 0.2 * calm, "the slowdown is mild at strength 1 (%.1f px of %.1f)" % [calm - against, calm])
