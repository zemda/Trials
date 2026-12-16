extends RamTest

const WALL := [
	"#....................................#",
	"#....................................#",
	"#....................................#",
	"#.................###.........#......#",
	"#.................BBB.........#......#",
	"#.................BBB.........#......#",
	"#....R............BBB.........#......#",
	"######################################",
]


func _run() -> PackedFloat32Array:
	var made := arena(WALL)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	var ground := floor_y(made, 7)
	await stand(ram.global_position.x + 120.0, ground, 0)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - 4.0, ram.back_top() - 2.0, 0)
	var trace := PackedFloat32Array()
	for tick in ticks_for(4.0):
		await get_tree().physics_frame
		trace.append(ram.global_position.x)
		trace.append(ram.global_position.y)
		trace.append(player().global_position.x - ram.global_position.x)
		trace.append(float(ram.fsm.current_state.get_index()))
	await finish(made)
	return trace


func test_the_same_inputs_give_the_same_charge() -> void:
	await host_level()
	var first := await _run()
	var second := await _run()
	var mismatch := -1
	var worst := 0.0
	for i in mini(first.size(), second.size()):
		var gap := absf(first[i] - second[i])
		if i % 4 != 3:
			worst = maxf(worst, gap)
		if (i % 4 == 3 and gap > 0.0) or gap > 0.01:
			mismatch = i
			break
	metric("ticks_compared", floori(first.size() / 4.0))
	metric("largest_position_gap_px", worst)
	check(first.size() == second.size() and mismatch < 0, "two runs differ at sample %d (states must match exactly, positions within 0.01 px)" % mismatch)
