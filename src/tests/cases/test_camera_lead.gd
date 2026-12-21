extends "res://tests/hook_toy_test.gd"

const RIDE_TICKS := 90
const RAIL_Y := 40.0
const FEET_Y := 189.0


func _camera() -> PlayerCamera:
	return player().get_node("Camera2D")


func _arena() -> void:
	await build_arena()
	fill(-40, 12, 60, 14)


func _ride() -> void:
	await _arena()
	var rail := add_rail_hook(ARENA_ORIGIN + Vector2(0, RAIL_Y), PackedVector2Array([Vector2.ZERO, Vector2(240, 0)]), {"speed": 120.0})
	await physics_frames(3)
	await reset_player(Vector2(rail.carriage_position().x + 20.0, ARENA_ORIGIN.y + FEET_Y), 10)
	shoot_at(lead_aim(rail, hook.global_position) if rail.active else strap_bite(rail))
	await hooked_tick(60)
	await physics_frames(RIDE_TICKS)


func test_lead_is_the_same_at_any_tick_rate() -> void:
	await _ride()
	var offsets: Array[Vector2] = []
	for rate in [60, 144]:
		var lead := CameraLead.new(player(), hook)
		for i in rate:
			lead.update(1.0 / rate, get_viewport().get_visible_rect().size / _camera().zoom)
		offsets.append(lead.offset)
	check(offsets[0].distance_to(offsets[1]) < 0.5, "lead differs between 60 and 144 ticks: %s" % [offsets])
