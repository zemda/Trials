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


func _stand(dir: Vector2, strength: float, props: Dictionary = {}) -> float:
	await arena_begin()
	floor_box()
	big_zone(dir, strength, props)
	await place_player(Vector2.ZERO)
	await physics_frames(20)
	var start := player().global_position.x
	await physics_frames(120)
	var moved := player().global_position.x - start
	await arena_end()
	return moved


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


func test_standing_still_is_safe_unless_the_zone_pushes() -> void:
	var calm := await _stand(Vector2.RIGHT, 1.0)
	var strong := await _stand(Vector2.RIGHT, 3.0)
	var pushed := await _stand(Vector2.RIGHT, 3.0, {"push_idle": true})
	var weak_pushed := await _stand(Vector2.RIGHT, 1.0, {"push_idle": true})
	metric("stand_strength1_px", snappedf(calm, 0.01))
	metric("stand_strength3_px", snappedf(strong, 0.01))
	metric("stand_push_idle_strength3_px", snappedf(pushed, 0.1))
	check(absf(calm) < 0.01, "a standing player is not moved by strength 1")
	check(absf(strong) < 0.01, "a standing player is not moved even by strength 3")
	check(pushed > 20.0, "push_idle lets a strong wind slide the player (%.1f px)" % pushed)
	check(absf(weak_pushed) < 0.01, "push_idle needs a strong wind (%.2f px)" % weak_pushed)


func test_the_player_leans_into_the_wind() -> void:
	await arena_begin()
	floor_box()
	big_zone(Vector2.RIGHT, 1.5)
	await place_player(Vector2.ZERO)
	await physics_frames(40)
	var sprite_rotation := absf(player().animated_sprite_2d.rotation)
	metric("lean_rad", snappedf(sprite_rotation, 0.001))
	check(sprite_rotation > 0.01, "the sprite leans while the wind blows")
	await arena_end()
