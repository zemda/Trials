extends "res://tests/cases/rope_test.gd"
## How far the rope throws the player, compared with the rope it replaced.
##
## A full grid search over the scripted strategy of rope_test.gd (grip segment,
## number of pumped half swings, release angle, direction) runs only when asked
## for, because it simulates thousands of swings:
##   tools/test.sh --filter=test_reach_search --rope-search
## optionally narrowed with --rope-dirs=1,-1 --rope-segs=2,3 --rope-counts=10 --rope-halves=0,2
## --rope-angles=-20,70 and tuned with --rope-set=jump_up_speed:300,gravity_scale:1.2
## so several processes can share the work; --rope-paths also prints every
## flight path. Each trial prints one "TRIAL ..."
## line and each process ends with "SEARCH_BEST ..." lines for its own trials.

## Reach of the rigid-body rope (RigidBody2D segments joined by PinJoint2D) that
## the current rope replaced, measured on commit d126720 with the search above:
## grip segments 2-9, half swings 0-6, 8, 10, 12, 16 and 20 (10+ only for
## segments 8 and 9, they did not improve on 8), release angles -60..85 degrees
## in 2.5 degree steps, both directions; 3709 trials released. Distances are in
## px from the anchor's x to where the player's feet cross the line anchor.y +
## tiles * 16 going down, best over both directions (right / left listed too).
## The best releases were all on the bottom segment (9) after 6-8 pumped half
## swings, 25-32.5 degrees past the vertical.
## apex: the highest rise of the feet above the release point;
## highest_above_anchor: the highest the feet got above the anchor.
## seconds_to_90_percent: the shortest attach-to-release time of a trial that
## reached 90 % of the best distance at that height.
## Levels 1, 2 and 4 only use segment_count 10.
const BASELINE := {
	10: {
		"reach": {0: 203.36, 2: 230.83, 4: 250.36, 6: 266.35},
		"reach_right": {0: 200.74, 2: 227.65, 4: 246.96, 6: 262.84},
		"reach_left": {0: 203.36, 2: 230.83, 4: 250.36, 6: 266.35},
		"apex": 83.95,
		"highest_above_anchor": 52.5,
		"seconds_to_90_percent": {0: 1.98, 2: 1.95, 4: 1.95, 6: 1.93},
	},
}

## The quick search of the regular suite: the bottom grip, where the best
## releases of the old and the new rope both were, release angles from the
## bottom to 55 degrees and up to 4 pumped half swings (the swing reaches its
## cap after about 3). On the current rope it finds the same best distances as
## the full search.
const QUICK_SEGMENT := 9
const QUICK_HALF_SWINGS := [0, 1, 2, 3, 4]
const QUICK_ANGLE_MIN_DEG := 0.0
const QUICK_ANGLE_MAX_DEG := 55.0
## The new rope must throw at least as far as the old one at every height, and
## not much further, so the levels built around the old rope keep working.
const MIN_REACH_RATIO := 1.0
const MAX_REACH_RATIO := 1.25

## Release angles from -60 to 85 degrees in 2.5 degree steps.
const SEARCH_ANGLE_MIN_DEG := -60.0
const SEARCH_ANGLE_MAX_DEG := 85.0
const SEARCH_ANGLE_STEP_DEG := 2.5
const SEARCH_HALF_SWINGS := [0, 1, 2, 3, 4, 5, 6, 8]


func test_reach_against_baseline() -> void:
	var count := 10
	var baseline: Dictionary = BASELINE[count]
	var trials: Array[Dictionary] = []
	for half_swings in QUICK_HALF_SWINGS:
		for angle in _search_angles(QUICK_ANGLE_MIN_DEG, QUICK_ANGLE_MAX_DEG):
			var r := await run_trial(count, 1, QUICK_SEGMENT, half_swings, angle)
			if r.released:
				r.strategy = [half_swings, angle]
				trials.append(r)
	if not check(not trials.is_empty(), "no trial released"):
		return

	var apex := 0.0
	var highest := -INF
	for r in trials:
		apex = maxf(apex, r.apex_height)
		highest = maxf(highest, r.apex_height - r.release_position.y)
	var best_far: Dictionary = {}
	for tiles in REACH_HEIGHTS_TILES:
		var best: Dictionary = {}
		for r in trials:
			if r.reach.get(tiles, -INF) > best.get("reach", {}).get(tiles, -INF):
				best = r
		if not check(not best.is_empty(), "no trial got down to %d tiles below the anchor" % tiles):
			continue
		var distance: float = best.reach[tiles]
		var fastest := INF
		for r in trials:
			if r.reach.get(tiles, -INF) >= 0.9 * distance:
				fastest = minf(fastest, r.release_frame / 60.0)
		var old_distance: float = baseline.reach[tiles]
		var ratio := distance / old_distance
		var key := "%d_tiles_below" % tiles
		metric(key + "_reach_px", snappedf(distance, 0.01))
		metric(key + "_old_reach_px", old_distance)
		metric(key + "_ratio", snappedf(ratio, 0.001))
		metric(key + "_best_half_swings_and_angle", "%d, %.1f" % best.strategy)
		metric(key + "_seconds_to_90_percent", snappedf(fastest, 0.01))
		metric(key + "_old_seconds_to_90_percent", baseline.seconds_to_90_percent[tiles])
		check(ratio >= MIN_REACH_RATIO and ratio <= MAX_REACH_RATIO,
				"reach %d tiles below the anchor is %.1f px, %.3f of the old %.1f px" % [tiles, distance, ratio, old_distance])
		best_far = best
	metric("apex_above_release_px", snappedf(apex, 0.01))
	metric("old_apex_above_release_px", baseline.apex)
	metric("highest_above_anchor_px", snappedf(highest, 0.01))
	metric("old_highest_above_anchor_px", baseline.highest_above_anchor)
	if best_far.is_empty():
		return

	# The swing is symmetric: the same strategy to the left goes as far.
	var deepest: int = REACH_HEIGHTS_TILES.back()
	var mirrored := await run_trial(count, -1, QUICK_SEGMENT, best_far.strategy[0], best_far.strategy[1])
	if check(mirrored.released, "the mirrored trial did not release"):
		check_near(mirrored.reach.get(deepest, 0.0), best_far.reach[deepest], 0.5, "reach to the left")


func test_reach_search() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--rope-search"):
		return
	_apply_setting_overrides(args)
	var counts := _int_list_arg(args, "--rope-counts=", [10])
	var dirs := _int_list_arg(args, "--rope-dirs=", [1, -1])
	for count in counts:
		var segs := _int_list_arg(args, "--rope-segs=", range(2, count))
		var trials: Array[Dictionary] = []
		for dir in dirs:
			for seg in segs:
				for half_swings in _int_list_arg(args, "--rope-halves=", SEARCH_HALF_SWINGS):
					for angle in _search_angles(SEARCH_ANGLE_MIN_DEG, SEARCH_ANGLE_MAX_DEG):
						# Each trial is short; the session watchdog is meant for a single test, so
						# the search restarts its window per trial.
						session._frames_in_test = 0
						var r := await run_trial(count, dir, seg, half_swings, angle)
						if not r.released:
							continue
						trials.append(r)
						if args.has("--rope-paths"):
							_print_path(count, dir, seg, half_swings, angle, r)
						print("TRIAL count=%d dir=%d seg=%d half=%d deg=%.1f frame=%d apex=%.2f rx=%.2f ry=%.2f r0=%s r2=%s r4=%s r6=%s" % [
								count, dir, seg, half_swings, angle, r.release_frame, r.apex_height,
								r.release_position.x, r.release_position.y,
								_fmt(r.reach, 0), _fmt(r.reach, 2), _fmt(r.reach, 4), _fmt(r.reach, 6)])
		_print_search_summary(count, trials)


## For offline reachability checks against level geometry.
func _print_path(count: int, dir: int, seg: int, half_swings: int, angle: float, r: Dictionary) -> void:
	var points := PackedStringArray()
	for point: Vector2 in r.path:
		points.append("%.1f,%.1f" % [point.x, point.y])
	print("PATH count=%d dir=%d seg=%d half=%d deg=%.1f frame=%d %s" % [count, dir, seg, half_swings, angle,
			r.release_frame, ";".join(points)])


func _print_search_summary(count: int, trials: Array[Dictionary]) -> void:
	var apex := 0.0
	for r in trials:
		apex = maxf(apex, r.apex_height)
	for tiles in REACH_HEIGHTS_TILES:
		var best := 0.0
		for r in trials:
			best = maxf(best, r.reach.get(tiles, 0.0))
		var fastest := INF
		for r in trials:
			if r.reach.get(tiles, 0.0) >= 0.9 * best:
				fastest = minf(fastest, r.release_frame / 60.0)
		print("SEARCH_BEST count=%d tiles=%d reach=%.2f seconds_to_90_percent=%.2f apex=%.2f" % [count, tiles, best, fastest, apex])


## --rope-set=name:value,... changes the shared RopeSettings for this run, for tuning.
func _apply_setting_overrides(args: PackedStringArray) -> void:
	var settings: RopeSettings = load("res://nodes/environment/world/rope/RopeSettings.tres")
	for argument in args:
		if argument.begins_with("--rope-set="):
			for pair in argument.trim_prefix("--rope-set=").split(","):
				var parts := pair.split(":")
				settings.set(parts[0], float(parts[1]))
				print("SETTING ", parts[0], "=", settings.get(parts[0]))


## Release angles from low to high in SEARCH_ANGLE_STEP_DEG steps; the search
## can narrow them with --rope-angles=low,high.
func _search_angles(low: float, high: float) -> Array[float]:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--rope-angles="):
			var parts := argument.trim_prefix("--rope-angles=").split(",")
			low = float(parts[0])
			high = float(parts[1])
	var angles: Array[float] = []
	var angle := low
	while angle <= high:
		angles.append(angle)
		angle += SEARCH_ANGLE_STEP_DEG
	return angles


func _fmt(reach: Dictionary, tiles: int) -> String:
	return "%.2f" % reach[tiles] if reach.has(tiles) else "-"


func _int_list_arg(args: PackedStringArray, prefix: String, fallback: Array) -> Array:
	for argument in args:
		if argument.begins_with(prefix):
			var values := []
			for part in argument.trim_prefix(prefix).split(","):
				values.append(int(part))
			return values
	return fallback
