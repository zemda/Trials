extends HoundTest

const CATCH_SECONDS := 15.0

const GAPS := [
	"..........................................",
	"..........................................",
	"S......................................P..",
	"#####...#####....######...#####...########",
]
const STEPS := [
	"...............................",
	"...............................",
	"......................P........",
	"..................#############",
	"..............#####............",
	"..........#########............",
	"S.....#############............",
	"###############################",
]
const DROPS := [
	"S.......................",
	"######..................",
	"........................",
	"........######..........",
	"........................",
	"................P.......",
	"########################",
]
const CEILING := [
	"...............",
	"...........P...",
	"#######....#...",
	"...........#...",
	"S..........#...",
	"###############",
]


func test_catches_a_standing_player_across_arenas() -> void:
	await host_level()
	for entry in [["gaps", GAPS], ["steps", STEPS], ["drops", DROPS], ["ceiling", CEILING]]:
		var label: String = entry[0]
		var made := arena(entry[1])
		await place_player(made, made.cell("P"))
		var hound := spawn(made, made.cell("S"), {"lethal": false})
		hound.wake()
		var seconds := await wait_for(func() -> bool: return hound.catches > 0, CATCH_SECONDS)
		check(seconds >= 0.0, "%s: no catch in %.0f s (state %s, on %s, %s)" % [label, CATCH_SECONDS,
				hound.state_name(), cell_of(made, hound), hound.hunt.last_failure])
		metric("catch_seconds_" + label, snappedf(seconds, 0.01))
		await finish(made)


const LEAP := [
	"..........................................",
	"..........................................",
	"..........................................",
	"..........................................",
	"..........................................",
	"..................................C####...",
	"..................................#####...",
	"S.................A...............#####...",
	"##########################################",
]
const ISLAND := [
	"..........................................",
	".........................P................",
	"........................###...............",
	"..........................................",
	"..........................................",
	"..........................................",
	"..........................................",
	"S.......................................Q.",
	"##########################################",
]
const SPLIT := [
	"......................................................",
	"......................................................",
	"......................................................",
	"........................P.............................",
	"..................#############.......................",
	"................................##....................",
	"......................................................",
	"...................................##.................",
	"S.....................................................",
	"######################################################",
]
const PREDICTION_PX := 8.0
const HOLD_SECONDS := 3.0
const RESUME_SECONDS := 0.3


func test_airborne_player_is_met_where_they_land() -> void:
	await host_level()
	var cases := [
		["standing_jump", "A", [] as Array[StringName], 0],
		["running_jump", "A", [&"move_right"] as Array[StringName], 20],
		["step_off", "C", [&"move_left"] as Array[StringName], 0],
	]
	for entry in cases:
		var label: String = entry[0]
		var made := arena(LEAP)
		await place_player(made, made.cell(entry[1]))
		var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0})
		hound.wake()
		await physics_frames(40)
		for action in entry[2]:
			press(action)
		await physics_frames(entry[3])
		if label != "step_off":
			press(&"move_up")
		var airborne := 0
		while player().is_on_floor() and airborne < 120:
			airborne += 1
			await get_tree().physics_frame
		var apex := Vector2.INF
		var goal_at_apex := Vector2.INF
		var first := Vector2.INF
		var landed := Vector2.INF
		for frame in 240:
			if first == Vector2.INF and frame == 3:
				first = hound.predicted_player_spot()
			if apex == Vector2.INF and player().velocity.y >= 0.0:
				apex = hound.predicted_player_spot()
			if goal_at_apex == Vector2.INF and apex != Vector2.INF and frame >= 1:
				goal_at_apex = hound.hunt.destination() if hound.hunt.route != null else Vector2.INF
			await get_tree().physics_frame
			if player().is_on_floor():
				landed = player().global_position
				break
		await release_inputs()
		check(landed != Vector2.INF, "%s: the player lands" % label)
		var apex_error := apex.distance_to(landed)
		var early_error := first.distance_to(landed)
		check(apex_error <= PREDICTION_PX, "%s: predicted at the apex within %.0f px (off by %.1f)" % [label,
				PREDICTION_PX, apex_error])
		metric(label + "_apex_error_px", snappedf(apex_error, 0.01))
		metric(label + "_apex_error_xy", [snappedf(apex.x - landed.x, 0.01), snappedf(apex.y - landed.y, 0.01)])
		metric(label + "_early_error_px", snappedf(early_error, 0.01))
		if goal_at_apex != Vector2.INF:
			metric(label + "_goal_dx_px", snappedf(absf(goal_at_apex.x - landed.x), 0.01))
			check(absf(goal_at_apex.x - landed.x) <= 16.0, "%s: the hound runs for the landing spot (goal %s, landed %s)"
					% [label, goal_at_apex, landed])
		await finish(made)


func test_unreachable_player_is_watched_then_chased_at_once() -> void:
	await host_level()
	var made := arena(ISLAND)
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0})
	hound.wake()
	var island_x := made.center(made.cell("P")).x
	var arrived := await wait_for(func() -> bool:
		return hound.hunt.unreachable and not hound.hunt.is_navigating() and hound.velocity.x == 0.0 \
				and absf(hound.global_position.x - island_x) < 48.0, 10.0)
	check(arrived >= 0.0, "it waits near the island (at %s, unreachable %s)" % [hound.global_position, hound.hunt.unreachable])
	metric("arrive_seconds", snappedf(arrived, 0.01))
	metric("hold_offset_px", snappedf(absf(hound.global_position.x - island_x), 0.01))
	var low := hound.global_position.x
	var high := low
	var reversals := 0
	var last_sign := 0
	for frame in ticks_for(HOLD_SECONDS):
		await get_tree().physics_frame
		low = minf(low, hound.global_position.x)
		high = maxf(high, hound.global_position.x)
		var heading := signi(roundi(hound.velocity.x))
		if heading != 0:
			if last_sign != 0 and heading != last_sign:
				reversals += 1
			last_sign = heading
	check(high - low <= 2.0, "it holds still while the player is out of reach (moved %.1f px)" % (high - low))
	check(reversals == 0, "no back and forth while holding (%d reversals)" % reversals)
	metric("hold_jitter_px", snappedf(high - low, 0.01))
	metric("hold_reversals", reversals)

	var start_x := hound.global_position.x
	GameManager.place_player_in_level(made.center(made.cell("Q")), true)
	var resumed := await wait_for(func() -> bool:
		return hound.velocity.x > 0.0 and hound.global_position.x > start_x + 0.5, 2.0)
	check(resumed >= 0.0 and resumed <= RESUME_SECONDS, "the chase resumes within %.2f s of a route existing (took %.3f s)"
			% [RESUME_SECONDS, resumed])
	metric("resume_seconds", snappedf(resumed, 0.001))
	var reached := await wait_for(func() -> bool: return absf(hound.global_position.x - made.center(made.cell("Q")).x) < 16.0, 6.0)
	check(reached >= 0.0, "it reaches the player once they come down")
	await finish(made)


func test_runner_and_leaper_split_where_their_jumps_differ() -> void:
	await host_level()
	var made := arena(SPLIT)
	await place_player(made, made.cell("P"))
	var runner := spawn(made, made.cell("S"), {"lunge_range": 0.0}, RUNNER)
	var leaper := spawn(made, made.cell("S"), {"lunge_range": 0.0}, LEAPER)
	runner.wake()
	leaper.wake()
	var player_cell := made.cell("P")
	var furthest := {runner: -1000, leaper: -1000}
	var arrived := {runner: -1.0, leaper: -1.0}
	for frame in ticks_for(14.0):
		await get_tree().physics_frame
		for hound in [runner, leaper]:
			var cell := cell_of(made, hound)
			furthest[hound] = maxi(furthest[hound], cell.x)
			if arrived[hound] < 0.0 and hound.is_on_floor() and cell.y == player_cell.y \
					and absi(cell.x - player_cell.x) <= 2:
				arrived[hound] = (frame + 1) / float(Engine.physics_ticks_per_second)
		if arrived[runner] >= 0.0 and arrived[leaper] >= 0.0:
			break
	var shelf_end := made.cell("S").x + 30
	check(arrived[runner] >= 0.0 and arrived[leaper] >= 0.0, "both reach the shelf (runner %.2f s, leaper %.2f s)"
			% [arrived[runner], arrived[leaper]])
	check(furthest[runner] > shelf_end, "the Runner climbs the steps past the shelf (furthest column %d)"
			% (furthest[runner] - made.cell("S").x))
	check(furthest[leaper] <= shelf_end, "the Leaper jumps straight up (furthest column %d)"
			% (furthest[leaper] - made.cell("S").x))
	metric("runner_seconds", snappedf(arrived[runner], 0.01))
	metric("leaper_seconds", snappedf(arrived[leaper], 0.01))
	metric("runner_furthest_column", furthest[runner] - made.cell("S").x)
	metric("leaper_furthest_column", furthest[leaper] - made.cell("S").x)
	await finish(made)


func test_same_start_gives_the_same_chase() -> void:
	await host_level()
	var first := await _record_chase()
	var second := await _record_chase()
	var worst := 0.0
	var differing := 0
	for i in mini(first.size(), second.size()):
		var gap: float = (first[i] as Vector3).distance_to(second[i])
		worst = maxf(worst, gap)
		if gap > 0.0:
			differing += 1
	check(first.size() == second.size() and first.size() > 0, "both runs recorded (%d, %d ticks)" % [first.size(), second.size()])
	check(differing == 0, "the two runs match on every tick (%d ticks differ, worst %.4f)" % [differing, worst])
	metric("ticks_compared", first.size())
	metric("worst_difference", worst)


func _record_chase() -> Array:
	var made := arena(GAPS)
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lethal": false})
	hound.wake()
	var samples := []
	for frame in ticks_for(7.0):
		await get_tree().physics_frame
		samples.append(Vector3(hound.global_position.x, hound.global_position.y, hound.fsm.current_state.state_index))
	await finish(made)
	return samples
