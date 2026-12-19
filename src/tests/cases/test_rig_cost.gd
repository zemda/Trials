extends TrialsTest

const TICKS := 200
const ROUNDS := 4
const BUDGET_US := 120.0


func test_cost_per_tick() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	var rig: PlayerRig = player().get_node("Rig")
	press("move_right")
	await physics_frames(40)
	var best := INF
	for attempt in ROUNDS:
		var start := Time.get_ticks_usec()
		for tick in TICKS:
			rig._physics_process(1.0 / Engine.physics_ticks_per_second)
		best = minf(best, float(Time.get_ticks_usec() - start) / TICKS)
	release("move_right")
	metric("us_per_tick", snappedf(best, 1.0))
	check(best < BUDGET_US, "the rig costs less than 120 us per tick")
