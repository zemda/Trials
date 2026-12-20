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


func test_replay_rig_cost_per_tick() -> void:
	GameOptions.set_rig_enabled(true)
	await load_level("res://levels/level01/Level01.tscn")
	var run := GhostRun.new()
	var origin := player().global_position
	var step_dt := 1.0 / float(Engine.physics_ticks_per_second)
	for i in 180:
		var t := float(i) / GhostRecorder.SAMPLE_RATE
		run.add_sample(t, origin + Vector2(float(i) * 4.0, 0.0), "run", false, true, RigStateCodec.BIT_FLOOR)
	run.level_time = run.times[run.sample_count() - 1]
	var playback := GhostPlayback.new()
	get_tree().current_scene.add_child(playback)
	playback.setup(run, player())
	if not check(playback.uses_rig(), "v3 ghost uses the rig"):
		playback.queue_free()
		return
	playback.set_manual_time(0.0)
	var best := INF
	for attempt in ROUNDS:
		var t := 0.0
		playback.apply_time(0.0)
		var start := Time.get_ticks_usec()
		for tick in TICKS:
			t += step_dt
			playback.apply_time(t)
		best = minf(best, float(Time.get_ticks_usec() - start) / TICKS)
	playback.queue_free()
	metric("ghost_rig_us_per_tick", snappedf(best, 1.0))
	check(best < BUDGET_US, "the ghost rig costs %.1f us per tick (budget %.0f)" % [best, BUDGET_US])
