extends "res://tests/cases/rope_test.gd"

const ZONE := preload("res://nodes/environment/world/wind/wind_zone.tscn")
const SEGMENTS := 10


func _zone(dir: Vector2, strength: float, props: Dictionary = {}) -> WindZone:
	var zone: WindZone = ZONE.instantiate()
	zone.size = Vector2i(40, 30)
	zone.direction = dir
	zone.strength = strength
	for key: String in props:
		zone.set(key, props[key])
	zone.position = Vector2(0.0, 100.0)
	arena.add_child(zone)
	return zone


func _tip_offset() -> float:
	var points := rope.point_positions()
	return points[points.size() - 1].x - anchor_position().x


func test_free_rope_leans_with_the_wind_and_settles() -> void:
	for dir in [Vector2.RIGHT, Vector2.LEFT]:
		await build_arena(SEGMENTS)
		_zone(dir, 1.0)
		await physics_frames(900)
		var first := _tip_offset()
		var low := first
		var high := first
		for i in 120:
			await physics_frames(1)
			low = minf(low, _tip_offset())
			high = maxf(high, _tip_offset())
		var label := "right" if dir.x > 0.0 else "left"
		metric("free_lean_%s_px" % label, snappedf(first, 0.1))
		metric("free_jitter_%s_px" % label, snappedf(high - low, 0.001))
		check(first * dir.x > 5.0, "a free rope leans %s (%.1f px)" % [label, first])
		check(high - low < 1.5, "a free rope in steady wind holds a steady lean (wobbles %.3f px)" % (high - low))
		free_arena()


func test_free_rope_falls_back_when_the_wind_stops() -> void:
	await build_arena(SEGMENTS)
	var zone := _zone(Vector2.RIGHT, 1.0)
	await physics_frames(400)
	check(absf(_tip_offset()) > 5.0, "the rope leans while it blows")
	zone.queue_free()
	await physics_frames(900)
	metric("rope_after_wind_px", snappedf(_tip_offset(), 0.01))
	check(absf(_tip_offset()) < 1.0, "the rope hangs straight again (%.2f px off)" % _tip_offset())
	free_arena()


func test_held_rope_swings_towards_the_wind_and_gains_no_energy() -> void:
	await build_arena(SEGMENTS)
	_zone(Vector2.RIGHT, 1.0)
	await attach_at_bottom()
	var lean := rad_to_deg(atan(WindZone.BASE_ACCEL / 980.0))
	var highest := -INF
	var lowest := INF
	var sum := 0.0
	var count := 0
	for i in 900:
		await physics_frames(1)
		var angle := hands_angle()
		highest = maxf(highest, angle)
		lowest = minf(lowest, angle)
		if i >= 300:
			sum += angle
			count += 1
	metric("held_equilibrium_deg", snappedf(lean, 0.1))
	metric("held_peak_deg", snappedf(highest, 0.1))
	metric("held_mean_deg", snappedf(sum / count, 0.1))
	check(highest > 0.5 * lean, "the held rope swings out with the wind (%.1f deg)" % highest)
	check(highest <= 2.0 * lean + 3.0, "a held rope never swings further than twice the lean (%.1f of %.1f deg)" % [highest, 2.0 * lean])
	check(lowest > -3.0, "it does not swing against the wind (%.1f deg)" % lowest)
	check(sum / count > 0.3 * lean, "its average lean is with the wind (%.1f deg)" % (sum / count))
	free_arena()


func test_a_held_rope_stays_controllable_in_wind() -> void:
	await build_arena(SEGMENTS)
	_zone(Vector2.RIGHT, 1.0)
	await attach_at_bottom()
	press("climb_rope_up")
	await physics_frames(60)
	release("climb_rope_up")
	var climbed := rope.max_held_length() - grip_length()
	metric("climbed_px", snappedf(climbed, 0.1))
	check(climbed > 10.0, "the player can still climb in wind (%.1f px)" % climbed)
	check(is_attached(), "and stays on the rope")
	check(rope.max_link_error() < 2.0, "links keep their length in wind (%.2f px)" % rope.max_link_error())
	await press_for_one_frame("jump_off_rope")
	await physics_frames(2)
	check(not is_attached(), "the player can still jump off")
	free_arena()
