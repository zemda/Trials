extends PhaseTest


func test_a_ground_jump_swaps_once() -> void:
	await stage([[1, 3, -3, 1, 1]])
	await jump_once()
	check(swaps == [1], "one jump swaps to B once (swaps %s)" % [swaps])
	check(jumps[0] == 1, "one jump signal (%d)" % jumps[0])
	await settle()
	check(swaps == [1], "landing does not swap (swaps %s)" % [swaps])


func test_every_second_jump_returns_to_a() -> void:
	await stage()
	for i in 3:
		await jump_once()
		await settle()
	check(swaps == [1, 0, 1], "three jumps give B, A, B (swaps %s)" % [swaps])
