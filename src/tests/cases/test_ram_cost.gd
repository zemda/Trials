extends RamTest

const COUNT := 6
const WIDTH := 60


func _corridors() -> Array:
	var rows := []
	for i in COUNT:
		for r in 3:
			rows.append("#" + ".".repeat(WIDTH - 2) + "#")
		rows.append("#".repeat(WIDTH))
	return rows


func _measure(herd: Array[Ram], ticks: int) -> Dictionary:
	var best := {}
	for attempt in 4:
		var result := await _round(herd, ticks)
		if best.is_empty() or result["mean"] < best["mean"]:
			best = result
	return best


func _round(herd: Array[Ram], ticks: int) -> Dictionary:
	var total := 0
	var worst := 0
	for tick in ticks:
		await get_tree().physics_frame
		var sum := 0
		for ram in herd:
			sum += ram.tick_usec
		total += sum
		worst = maxi(worst, sum)
	return {"mean": total / float(ticks), "worst": worst}


func test_six_rams_cost_little() -> void:
	await host_level()
	var made := arena(_corridors())
	var herd: Array[Ram] = []
	for i in COUNT:
		herd.append(spawn(made, Vector2i(ARENA_ORIGIN.x + 4, ARENA_ORIGIN.y + i * 4 + 2), {"charge_distance": 2000.0}))
	await physics_frames(20)
	var idle := await _measure(herd, 30)
	for ram in herd:
		force_charge(ram, 1)
	await physics_frames(2)
	var charging := await _measure(herd, 12)
	var all_charging := true
	for ram in herd:
		all_charging = all_charging and ram.is_charging()
	metric("idle_us_per_tick_6", snappedf(idle["mean"], 0.1))
	metric("idle_worst_us_6", idle["worst"])
	metric("charging_us_per_tick_6", snappedf(charging["mean"], 0.1))
	metric("charging_worst_us_6", charging["worst"])
	check(all_charging, "all six were still charging while measured")
	check(idle["mean"] < 600.0, "six idle rams cost under 0.6 ms a tick (%.1f us)" % idle["mean"])
	check(charging["mean"] < 1200.0, "six charging rams cost under 1.2 ms a tick (%.1f us)" % charging["mean"])
	await finish(made)
