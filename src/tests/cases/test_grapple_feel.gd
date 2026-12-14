extends "res://tests/cases/grapple_test.gd"

const HOLD_TICKS := 120
const TARGETS: Array[Vector2i] = [Vector2i(8, -128), Vector2i(64, -128), Vector2i(-128, -128), Vector2i(176, -80)]
## Recorded before the corner fix: hook tick, then the player's offset from the floor start 0.25 s, 0.5 s and 2 s after hooking, and the velocity on the tick after release.
const PINNED := {
	"8_-128_ground_none": [8, Vector2(1.671, -18.873), Vector2(6.134, -65.68), Vector2(11.276, -96.935), Vector2(8.553, 0.0)],
	"8_-128_ground_left": [8, Vector2(-107.437, -28.578), Vector2(-167.587, -94.001), Vector2(76.049, -120.695), Vector2(61.499, 166.168)],
	"8_-128_ground_right": [8, Vector2(106.971, -20.869), Vector2(159.476, -70.521), Vector2(-48.426, -142.225), Vector2(88.078, 97.51)],
	"8_-128_jump_none": [5, Vector2(3.349, -96.935), Vector2(13.316, -96.935), Vector2(17.739, -96.934), Vector2(-0.601, 0.0)],
	"8_-128_jump_left": [5, Vector2(-12.236, -96.934), Vector2(-4.725, -96.935), Vector2(-3.425, -96.935), Vector2(33.787, 0.0)],
	"8_-128_jump_right": [5, Vector2(16.394, -96.935), Vector2(18.789, -96.935), Vector2(0.749, -96.933), Vector2(-21.652, 0.0)],
	"8_-128_fall_none": [5, Vector2(3.912, -12.05), Vector2(10.024, -53.452), Vector2(14.762, -96.934), Vector2(4.389, 0.0)],
	"8_-128_fall_left": [5, Vector2(-13.941, -20.13), Vector2(-20.688, -82.987), Vector2(-35.32, -122.287), Vector2(6.082, 62.885)],
	"8_-128_fall_right": [5, Vector2(16.827, -13.92), Vector2(28.569, -56.715), Vector2(24.773, -96.934), Vector2(-34.248, 0.0)],
	"64_-128_ground_none": [9, Vector2(11.833, -16.887), Vector2(43.782, -58.247), Vector2(103.075, -112.396), Vector2(0.0, -33.757)],
	"64_-128_ground_left": [9, Vector2(-104.64, -25.631), Vector2(-152.154, -81.82), Vector2(140.462, -130.081), Vector2(71.394, 165.952)],
	"64_-128_ground_right": [9, Vector2(118.108, -17.648), Vector2(192.447, -66.586), Vector2(-17.699, -161.942), Vector2(41.843, 111.269)],
	"64_-128_jump_none": [7, Vector2(17.529, -109.213), Vector2(27.325, -160.147), Vector2(24.925, -111.087), Vector2(0.0, -25.276)],
	"64_-128_jump_left": [7, Vector2(-9.255, -114.432), Vector2(14.289, -173.31), Vector2(-2.52, -97.882), Vector2(51.228, 28.138)],
	"64_-128_jump_right": [7, Vector2(29.49, -97.23), Vector2(45.268, -96.932), Vector2(87.417, -161.312), Vector2(19.672, 41.544)],
	"64_-128_fall_none": [7, Vector2(32.816, -13.678), Vector2(78.437, -54.085), Vector2(111.866, -130.748), Vector2(9.81, 64.555)],
	"64_-128_fall_left": [7, Vector2(-13.248, -23.655), Vector2(-6.04, -83.01), Vector2(-9.826, -124.588), Vector2(-33.42, 57.691)],
	"64_-128_fall_right": [7, Vector2(32.387, -15.687), Vector2(74.74, -57.254), Vector2(127.048, -129.201), Vector2(2.402, 47.787)],
	"-128_-128_ground_none": [12, Vector2(-12.128, -19.397), Vector2(-44.998, -67.528), Vector2(-89.196, -102.095), Vector2(0.0, -6.864)],
	"-128_-128_ground_left": [12, Vector2(-130.337, -19.96), Vector2(-224.047, -81.807), Vector2(-121.644, -145.073), Vector2(67.252, 0.0)],
	"-128_-128_ground_right": [12, Vector2(105.055, -15.925), Vector2(124.675, -49.551), Vector2(-203.289, -149.88), Vector2(69.236, 63.745)],
	"-128_-128_jump_none": [10, Vector2(-14.741, -89.493), Vector2(-56.614, -130.937), Vector2(-47.785, -88.05), Vector2(-61.92, 23.167)],
	"-128_-128_jump_left": [10, Vector2(-44.095, -89.303), Vector2(-88.925, -132.64), Vector2(-91.317, -98.708), Vector2(-0.567, 0.494)],
	"-128_-128_jump_right": [10, Vector2(6.869, -86.513), Vector2(-36.897, -120.937), Vector2(-51.387, -85.88), Vector2(-70.917, 50.873)],
	"-128_-128_fall_none": [10, Vector2(-12.047, -19.522), Vector2(-44.697, -67.981), Vector2(-89.23, -101.956), Vector2(-1.759, 3.713)],
	"-128_-128_fall_left": [10, Vector2(-52.944, -18.758), Vector2(-114.689, -69.422), Vector2(-155.873, -145.069), Vector2(-69.634, 0.0)],
	"-128_-128_fall_right": [10, Vector2(13.01, -14.778), Vector2(-13.411, -48.2), Vector2(-88.925, -118.619), Vector2(0.0, 46.689)],
	"176_-80_ground_none": [13, Vector2(23.208, -8.44), Vector2(86.511, -26.436), Vector2(215.075, -80.596), Vector2(0.0, 84.732)],
	"176_-80_ground_left": [13, Vector2(-111.372, -12.42), Vector2(-142.507, -37.597), Vector2(233.224, -88.806), Vector2(113.412, 107.386)],
	"176_-80_ground_right": [13, Vector2(134.004, -7.127), Vector2(229.598, -34.839), Vector2(173.673, -97.07), Vector2(107.443, 0.0)],
	"176_-80_jump_none": [12, Vector2(25.06, -65.483), Vector2(93.396, -71.594), Vector2(136.925, -75.998), Vector2(0.0, -14.442)],
	"176_-80_jump_left": [12, Vector2(-18.691, -66.119), Vector2(4.205, -73.408), Vector2(136.925, -69.013), Vector2(0.0, -16.391)],
	"176_-80_jump_right": [12, Vector2(60.644, -65.358), Vector2(136.925, -71.775), Vector2(136.925, -73.852), Vector2(0.0, -24.554)],
	"176_-80_fall_none": [12, Vector2(23.017, -8.734), Vector2(85.796, -27.545), Vector2(215.075, -73.301), Vector2(0.0, 81.267)],
	"176_-80_fall_left": [12, Vector2(-48.136, -13.492), Vector2(-53.935, -41.876), Vector2(256.257, -52.868), Vector2(-10.933, 3.11)],
	"176_-80_fall_right": [12, Vector2(86.868, -6.788), Vector2(186.789, -25.687), Vector2(155.73, -97.075), Vector2(62.264, 0.0)],
}


func test_normal_grapples_follow_the_recorded_trajectories() -> void:
	await build_arena()
	var floor_feet := ARENA_ORIGIN + Vector2(0, 189)
	var compared := 0
	for target in TARGETS:
		layer.clear()
		fill(-60, 12, 60, 14)
		var hook_y: int = 192 + target.y
		var stub_x0: int = floori((target.x - 24) / 16.0)
		fill(stub_x0, floori(hook_y / 16.0) - 1, stub_x0 + 3, floori(hook_y / 16.0) - 1)
		var point := add_hook_point(ARENA_ORIGIN + Vector2(target.x - 16, hook_y), 0.0)
		await physics_frames(3)
		for start in ["ground", "jump", "fall"]:
			for input in ["none", "left", "right"]:
				await reset_player(floor_feet if start != "fall" else ARENA_ORIGIN + Vector2(0, 120), 2)
				if start == "jump":
					await physics_frames(10)
					press("move_up")
					await physics_frames(8)
					release("move_up")
				else:
					await physics_frames(10 if start == "ground" else 12)
				var case_name := "%d_%d_%s_%s" % [target.x, target.y, start, input]
				_compare(case_name, await _grapple(ARENA_ORIGIN + Vector2(target.x, hook_y + 2.5), input, floor_feet))
				compared += 1
		point.queue_free()
		await physics_frames(2)
	check(compared == PINNED.size(), "compared %d of %d recorded grapples" % [compared, PINNED.size()])


func _grapple(aim: Vector2, input: String, origin: Vector2) -> Dictionary:
	if input != "none":
		press(input_action(input))
	shoot_at(aim)
	var positions: Array[Vector2] = []
	var hook_tick := -1
	for tick in 60 + HOLD_TICKS:
		await get_tree().physics_frame
		positions.append(player().global_position - origin)
		if hook_tick < 0 and player().fsm.current_state.state_name == &"GRAPPLING":
			hook_tick = tick
		if hook_tick >= 0 and tick - hook_tick == HOLD_TICKS:
			break
	release("grapple")
	await get_tree().physics_frame
	var release_velocity := player().velocity
	await physics_frames(19)
	return {"hook_tick": hook_tick, "positions": positions, "release_velocity": release_velocity}


func _compare(grapple_name: String, run: Dictionary) -> void:
	var expected: Array = PINNED[grapple_name]
	if not check(run.hook_tick == expected[0], "%s hooked on tick %d, recorded %d" % [grapple_name, run.hook_tick, expected[0]]):
		return
	var positions: Array[Vector2] = run.positions
	for i in 3:
		var tick: int = run.hook_tick + [15, 30, HOLD_TICKS][i]
		var tolerance: float = 0.01 if i < 2 else 1.0
		var actual := positions[tick]
		check(actual.distance_to(expected[i + 1]) <= tolerance,
				"%s at hook + %d ticks: %s, recorded %s" % [grapple_name, tick - run.hook_tick, actual, expected[i + 1]])
	check(run.release_velocity.distance_to(expected[4]) <= 1.0,
			"%s velocity after release: %s, recorded %s" % [grapple_name, run.release_velocity, expected[4]])
