extends TrialsTest
## Timing must not depend on how many frames the machine renders: the level clock
## feeds the leaderboard and looping platforms set the rhythm of a level.
##
## tools/test.sh runs at a fixed 60 FPS. Run this file again at another rate to
## check that the numbers do not move:
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=frame_rate

const LEVEL := "res://levels/level02/Level02.tscn"
const SECONDS := 10.0


func test_level_clock_runs_in_real_time() -> void:
	await load_level(LEVEL)
	var before := GameManager.get_level_time()
	await physics_frames(int(SECONDS * 60))
	var elapsed := GameManager.get_level_time() - before
	metric("clock_seconds_per_%d_real_seconds" % int(SECONDS), snappedf(elapsed, 0.01))
	check_near(elapsed, SECONDS, 0.1, "level clock drifted from real time")


func test_looping_platform_speed_is_per_second() -> void:
	var level := await load_level(LEVEL)
	var platform: MovingPlatform = null
	for node in level.find_children("*", "Path2D", true, false):
		if node is MovingPlatform and node.loop:
			platform = node
			break
	if not check(platform != null, "no looping platform in " + LEVEL):
		return

	var follow: PathFollow2D = platform.get_node("PathFollow2D")
	var length := platform.curve.get_baked_length()
	var travelled := 0.0
	var last := follow.progress
	var frames := 120
	for i in frames:
		await get_tree().physics_frame
		travelled += fposmod(follow.progress - last, length)
		last = follow.progress

	var per_second := travelled / (frames / 60.0)
	metric("looping_platform_px_per_second", snappedf(per_second, 0.1))
	var expected: float = platform.loop_speed * MovingPlatform.LOOP_SPEED_REFERENCE_FPS
	check_near(per_second, expected, expected * 0.05, "looping platform speed depends on the frame rate")
