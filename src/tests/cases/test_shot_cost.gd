extends ShotTest

const OPEN := [
	"............................",
	"............................",
	"............................",
	"............................",
	"............................",
	"............................",
	"..S.......P.................",
	"############################",
]
const BLOCKED := [
	"............................",
	"............................",
	"............................",
	"............................",
	"......##....................",
	"......##....................",
	"..S...##......P.............",
	"############################",
]
const SHOOTERS := 6


func _time_decisions(spitter: Enemy, runs: int) -> float:
	var started := Time.get_ticks_usec()
	for i in runs:
		spitter.weapon.plan_shot()
	return float(Time.get_ticks_usec() - started) / runs


func test_a_shot_decision_is_cheap() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	spitter.weapon.plan_shot()
	var open_us := _time_decisions(spitter, 200)
	metric("decision_open_us", snappedf(open_us, 1.0))
	check(open_us < 1000.0, "a decision on open ground stays under 1 ms (%.0f us)" % open_us)
	await finish()

	await stage(BLOCKED)
	spitter = await shooter(SPITTER, "S")
	await put_player("P")
	spitter.weapon.plan_shot()
	var blocked_us := _time_decisions(spitter, 100)
	metric("decision_blocked_us", snappedf(blocked_us, 1.0))
	check(blocked_us < 3000.0, "a decision that tries several arcs stays under 3 ms (%.0f us)" % blocked_us)
	await finish()


func test_six_shooters_cost_little_per_tick() -> void:
	await stage(OPEN)
	var spitters: Array[Enemy] = []
	for i in SHOOTERS:
		var spitter: Enemy = await shooter(SPITTER, "S")
		spitter.global_position += Vector2(0, -i * 2)
		spitters.append(spitter)
	await put_player("P")
	var ticks := 240
	var spent := 0
	for t in ticks:
		var started := Time.get_ticks_usec()
		for spitter in spitters:
			if is_instance_valid(spitter):
				spitter.weapon.try_fire()
		spent += Time.get_ticks_usec() - started
		await get_tree().physics_frame
	var per_tick_us := float(spent) / ticks
	metric("six_shooters_us_per_tick", snappedf(per_tick_us, 1.0))
	check(per_tick_us < 100.0, "six shooters cost %.1f us per tick on average" % per_tick_us)
	await finish()
