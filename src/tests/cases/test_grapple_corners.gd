extends "res://tests/cases/grapple_test.gd"

const MATRIX_TICKS := 180
const REACH_TICKS := 120
const LAYOUTS := {
	"corner_right": {
		"feet": Vector2(-8, 29), "velocity": Vector2(80, -80),
		"hooks": {"wall_below": Vector2(-0.5, 110), "below": Vector2(-7, 120), "below_steep": Vector2(-40, 120),
				"below_45": Vector2(-100, 128), "level": Vector2(-120, 15)},
		"reach": ["wall_below", "below", "below_steep"],
	},
	"corner_left": {
		"feet": Vector2(8, 29), "velocity": Vector2(-80, -80),
		"hooks": {"wall_below": Vector2(0.5, 110), "below": Vector2(7, 120), "below_steep": Vector2(40, 120),
				"below_45": Vector2(100, 128), "level": Vector2(120, 15)},
		"reach": ["wall_below", "below", "below_steep"],
	},
	"underside": {
		"feet": Vector2(0, 29), "velocity": Vector2(0, -80),
		"hooks": {"below": Vector2(0, 120), "below_slightly_right": Vector2(3, 120), "below_left": Vector2(-80, 110),
				"below_right": Vector2(80, 110), "level_left": Vector2(-120, 15), "level_right": Vector2(120, 15)},
		"reach": ["below", "below_slightly_right"],
	},
	"notch1": {
		"feet": Vector2(8, -35), "velocity": Vector2(0, -80),
		"hooks": {"below": Vector2(8, 100), "below_left": Vector2(-60, 100), "below_right": Vector2(76, 100),
				"far_left": Vector2(-150, 40), "far_right": Vector2(166, 40)},
		"reach": ["below"],
	},
	"notch2": {
		"feet": Vector2(9, -35), "velocity": Vector2(-60, -80),
		"hooks": {"below": Vector2(9, 100), "below_middle": Vector2(16, 100), "below_left": Vector2(-60, 100),
				"below_right": Vector2(92, 100), "far_left": Vector2(-150, 40), "far_right": Vector2(182, 40)},
		"reach": ["below", "below_middle"],
	},
	"corner_over_ledge": {
		"feet": Vector2(-8, 29), "velocity": Vector2(80, -80),
		"hooks": {"under_ledge_wall": Vector2(-0.5, 110), "under_ledge": Vector2(-20, 120), "past_ledge": Vector2(-70, 120)},
		"reach": ["under_ledge_wall", "under_ledge"],
	},
}


func test_corners_never_pin_the_player_and_lower_hooks_draw_them_out() -> void:
	await build_arena()
	var pinned: Array[String] = []
	var slow: Array[String] = []
	var slowest := 0
	for layout in LAYOUTS:
		await _build(layout)
		var data: Dictionary = LAYOUTS[layout]
		for label in data.hooks:
			for input in ["none", "left", "right"]:
				var case_name := "%s/%s/%s" % [layout, label, input]
				var result := await _hold_in_corner(data.feet, data.velocity, data.hooks[label], input)
				if result.pinned_at >= 0:
					pinned.append("%s from tick %d" % [case_name, result.pinned_at])
				if label in data.reach:
					slowest = maxi(slowest, result.reached_at if result.reached_at >= 0 else MATRIX_TICKS)
					if result.reached_at < 0 or result.reached_at > REACH_TICKS:
						slow.append("%s (%d)" % [case_name, result.reached_at])
	metric("slowest_ticks_to_reach_a_lower_hook", slowest)
	check(pinned.is_empty(), "the hook pinned the player in a corner: " + ", ".join(pinned))
	check(slow.is_empty(), "not within %d px of a lower hook after %d ticks: %s" % [NEAR_HOOK, REACH_TICKS, ", ".join(slow)])


func test_swinging_up_into_a_corner_over_a_wall_hook_does_not_pin() -> void:
	await build_arena()
	fill(-40, -3, 1, -1)
	fill(0, -3, 1, 30)
	fill(-40, 12, 1, 14)
	fill(-42, -3, -41, 14)
	var point := add_hook_point(ARENA_ORIGIN + Vector2(0, 40), PI / 2)
	await physics_frames(3)
	var pinned: Array[String] = []
	for dx in [40, 100, 200]:
		for input in ["none", "left", "right"]:
			await reset_player(ARENA_ORIGIN + Vector2(-dx, 191), 20, input)
			shoot_at(ARENA_ORIGIN + Vector2(-2, 48))
			var result := await _follow(240)
			if result.hooked_at < 0:
				pinned.append("dx %d %s never hooked" % [dx, input])
			elif result.pinned_at >= 0:
				pinned.append("dx %d %s from tick %d" % [dx, input, result.pinned_at])
	point.queue_free()
	check(pinned.is_empty(), "the hook pinned the player under the ceiling: " + ", ".join(pinned))


func test_level3_wall_hook_does_not_pin_the_player_under_its_ceiling() -> void:
	await use_level("res://levels/level03/Level03.tscn")
	var point: HookPoint = null
	for node in level.find_children("*", "Area2D", true, false):
		if node is HookPoint and node.global_position.distance_to(Vector2(3044, -656)) < 0.5:
			point = node
	if not check(point != null, "Level 3 has no hook point at (3044, -656)"):
		return
	point.is_one_time_use = false
	var center: Vector2 = point.get_node("CollisionShape2D").global_position
	var away: Vector2 = point.global_transform.basis_xform(Vector2.DOWN).normalized()
	var start := center + away * 90.0 - away.orthogonal() * 60.0
	await reset_player(start, 0)
	player().fsm.change_state_to(player().fsm.states[&"JUMP"])
	await physics_frames(12)
	press("move_right")
	shoot_at(center)
	var result := await _follow(300)
	check(result.hooked_at >= 0, "the hook point was not hooked")
	check(result.pinned_at < 0, "pinned under the ceiling from tick %d" % result.pinned_at)
	check(not player().is_dead, "the player died")


func _build(layout: String) -> void:
	layer.clear()
	match layout:
		"corner_right":
			fill(-30, -3, 1, -1)
			fill(0, -3, 1, 30)
		"corner_left":
			fill(-1, -3, 30, -1)
			fill(-2, -3, -1, 30)
		"underside":
			fill(-10, -3, 10, -1)
		"notch1":
			fill(-12, -6, 12, -1)
			fill(0, -4, 0, -1, false)
		"notch2":
			fill(-12, -6, 12, -1)
			fill(0, -4, 1, -1, false)
		"corner_over_ledge":
			fill(-30, -3, 1, -1)
			fill(0, -3, 1, 30)
			fill(-3, 3, -1, 4)
	await physics_frames(3)


## Puts the player into the corner, already hooked, on the first tick of the grapple.
func _hold_in_corner(feet_offset: Vector2, velocity: Vector2, hook_offset: Vector2, input: String) -> Dictionary:
	var feet := ARENA_ORIGIN + feet_offset
	var at := ARENA_ORIGIN + hook_offset
	await reset_player(feet, 0)
	press("grapple")
	if input != "none":
		press(input_action(input))
	await physics_frames(1)
	hook.cleanup_current_hook()
	hook_without_a_shot(at)
	for i in 10:
		player().teleport(feet)
		player().velocity = Vector2.ZERO
		await get_tree().physics_frame
		if hook.fsm.current_state.state_name == &"GRAPPLE" and player().fsm.current_state.state_name == &"GRAPPLING":
			break
	player().teleport(feet)
	player().velocity = velocity
	var result := await _follow(MATRIX_TICKS)
	release("grapple")
	release(input_action(input))
	return result


func _follow(ticks: int) -> Dictionary:
	var positions: Array[Vector2] = []
	var pressed: Array[bool] = []
	var hooked_at := -1
	var reached_at := -1
	for tick in ticks:
		await get_tree().physics_frame
		positions.append(player().global_position)
		if hooked_at < 0 and hook.is_hooked():
			hooked_at = tick
		var long_rope: bool = hook.is_hooked() and rope_length() > NEAR_HOOK
		pressed.append(long_rope and is_touching_terrain())
		if reached_at < 0 and hook.is_hooked() and not long_rope:
			reached_at = tick
	return {"hooked_at": hooked_at, "reached_at": reached_at, "pinned_at": first_pinned_tick(positions, pressed)}
