extends TrialsTest
## Follower tests: the test enemy (test_for_pf.tscn) executes routes on the
## planner test maps and has to end up standing on the goal cell, without a
## single replan, flying every jump and drop along the arc the planner checked.
## The first test compares the flight model itself with the engine.

const TESTER_SCENE := "res://nodes/enemy/test_for_pf/test_for_pf.tscn"
const S := "S"
const G := "G"
## Assassin and lurker bodies are about 5 px circles, the tester's is 7 px.
const SMALL_RADIUS := 5.0
## The flight model has to match the engine this closely, in pixels.
const MODEL_TOLERANCE := 0.1
## A followed flight may differ from its planned arc by this much (the launch
## point is reached within EnemyMove.ARRIVE_EPSILON).
const ARC_TOLERANCE := 0.25
const TIMEOUT_FRAMES := 900

const FLAT := [
	"S........G",
	"##########",
]
const GAP := [
	"S.........G",
	"###.......#",
]
const CEILING := [
	"...............",
	"...........G...",
	"#######....#...",
	"...........#...",
	"S..........#...",
	"###############",
]
const DROP := [
	"###........",
	"S..........",
	"###........",
	"...........",
	"...........",
	"........G..",
	"###########",
]
const ORIGIN := [
	"...................................",
	"S.......................G..........",
	"######.....######....######........",
	"...................................",
]
const RAMP := [
	".....R.....",
	"...../#\\...",
	"S.../###\\.G",
	"###########",
]
## Up a staircase of different step heights and back down the far side.
const STAIRS := [
	"..............T.........",
	"............#####.......",
	".........#..#####.......",
	"......#..#..#####...#...",
	"S.....#..#..#####...#..G",
	"########################",
]


func test_flight_model_matches_the_engine() -> void:
	# A ledge at row 0 ending at x = 5, a long floor 10 rows lower.
	var rows: Array = []
	rows.append("###########..............................")
	for i in 9:
		rows.append(".........................................")
	rows.append("#########################################")
	var arena := NavArena.create(self, rows, Vector2i(-5, 0))
	var drop := 10.0 * TILE_SIZE

	for radius in [0.0, SMALL_RADIUS]:
		for speed in [160.0, 100.0, 40.0]:
			await _compare_flight(arena, Vector2i(5, -1), radius, Vector2(speed, 0.0), drop,
					"walk-off r=%s vx=%s" % [radius, speed])
		for launch in [Vector2(0.0, -375.0), Vector2(160.0, -375.0), Vector2(-100.0, -243.75)]:
			await _compare_flight(arena, Vector2i(20, 9), radius, launch, 0.0,
					"jump r=%s v=%s" % [radius, launch])
		await _compare_flight(arena, Vector2i(5, -1), radius, Vector2(100.0, -375.0), drop,
				"jump down r=%s" % radius)


func test_walks_a_flat_floor() -> void:
	await _follow(FLAT, "flat")


func test_climbs_steps_of_one_to_four_cells() -> void:
	for height in range(1, 5):
		var rows: Array = ["......G"]
		for i in height:
			rows.append("......#")
		rows[rows.size() - 1] = "S.....#"
		rows.append("#######")
		await _follow(rows, "step %d" % height)


func test_jumps_the_widest_gap() -> void:
	await _follow(GAP, "gap")
	await _follow(GAP, "gap small", SMALL_RADIUS)


func test_goes_around_a_ceiling() -> void:
	await _follow(CEILING, "ceiling")


func test_walks_off_a_ledge() -> void:
	await _follow(DROP, "drop")
	await _follow(DROP, "drop small", SMALL_RADIUS)


func test_negative_coordinates_and_offset_tile_map() -> void:
	await _follow(ORIGIN, "origin", 0.0, Vector2i(-20, -2), Vector2(-2.0, 0.0))


func test_walks_up_a_ramp_and_over_a_hill() -> void:
	await _follow(RAMP, "ramp top", 0.0, Vector2i.ZERO, Vector2.ZERO, "R")
	await _follow(RAMP, "hill", 0.0)


func test_climbs_stairs_and_comes_down() -> void:
	await _follow(STAIRS, "stairs top", 0.0, Vector2i.ZERO, Vector2.ZERO, "T")
	await _follow(STAIRS, "stairs across")
	await _follow(STAIRS, "stairs across small", SMALL_RADIUS)


func test_gives_up_against_a_wall_the_graph_does_not_know() -> void:
	# The wall is placed after the graph was built, so every replan walks into
	# it again; after MAX_REPLANS the follower has to give up and stand still.
	var arena := NavArena.create(self, [
		"..........",
		"S........G",
		"##########",
	])
	var enemy := arena.spawn(TESTER_SCENE, arena.cell(S))
	await physics_frames(5)
	arena.tile_map.set_cell(Vector2i(5, 0), 1, Vector2i(1, 1))
	arena.tile_map.set_cell(Vector2i(5, 1), 1, Vector2i(1, 1))
	await physics_frames(2)
	var state: EnemyMove = enemy.fsm.current_state
	var failed := [false]
	state.navigation_failed.connect(func() -> void: failed[0] = true)
	if not check(state.move_to(arena.center(arena.cell(G))), "no route on the stale graph"):
		return
	var frames := 0
	while state.is_navigating() and frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
	await physics_frames(2)
	check(failed[0] and not state.is_navigating(), "the follower should give up (%s)" % state.last_failure)
	check(state.replan_count == EnemyMove.MAX_REPLANS, "replans before giving up: %d" % state.replan_count)
	check(state.last_failure.begins_with("gave up"), "failure reason: " + state.last_failure)
	check(enemy.is_on_floor() and enemy.velocity.x == 0.0, "the enemy stands still after giving up")
	check(frames < 5 * 60, "giving up took %d frames" % frames)


func test_replans_after_being_moved_off_the_route() -> void:
	# Mid-walk the enemy is put in the air beyond the block it was about to jump
	# (as a knock-back might); it lands off route, replans and still arrives.
	var arena := NavArena.create(self, [
		"..........................",
		"..........................",
		"..............####........",
		"S.............####.......G",
		"##########################",
	])
	var enemy := arena.spawn(TESTER_SCENE, arena.cell(S))
	await physics_frames(5)
	var state: EnemyMove = enemy.fsm.current_state
	var finished := [false]
	state.navigation_finished.connect(func() -> void: finished[0] = true)
	if not check(state.move_to(arena.center(arena.cell(G))), "no route over the block"):
		return
	await physics_frames(10)
	check(state.route.steps[state._step_index].type == NavStep.Type.WALK, "still walking towards the block")
	enemy.global_position = arena.center(Vector2i(21, 1))
	enemy.velocity = Vector2.ZERO
	var frames := 0
	while state.is_navigating() and frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
	await physics_frames(2)
	var cell := arena.pathfinder().standing_cell(enemy.get_movement_profile(), enemy.global_position)
	check(finished[0], "navigation did not finish (%s)" % state.last_failure)
	check(state.replan_count >= 1, "landing off the route should have caused a replan")
	check(cell == arena.cell(G), "stands on %s instead of the goal" % cell)


## Spawns a tester on S, sends it to the goal mark and checks how it got there.
func _follow(rows: Array, label: String, radius := 0.0, origin := Vector2i.ZERO, offset := Vector2.ZERO,
		goal_mark := G) -> void:
	var arena := NavArena.create(self, rows, origin, offset)
	var enemy := arena.spawn(TESTER_SCENE, arena.cell(S), radius)
	await physics_frames(5)
	var state: EnemyMove = enemy.fsm.current_state
	var goal := arena.cell(goal_mark)
	if not check(state.move_to(arena.center(goal)), "%s: no route (%s)" % [label, state.last_failure]):
		arena.queue_free()
		return
	var route := state.route
	var events := {"finished": false, "failed": false}
	state.navigation_finished.connect(func() -> void: events.finished = true)
	state.navigation_failed.connect(func() -> void: events.failed = true)

	# Record every flight from its launch tick and compare it with its arc. The
	# follower's private step state tells when a flight starts and ends.
	var flight: NavStep = null
	var flight_index := -1
	var positions := PackedVector2Array()
	var flights := 0
	var frames := 0
	while state.is_navigating() and frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
		if flight != null:
			positions.append(enemy.global_position)
			if not state._launched or state._step_index != flight_index or state.route != route:
				_check_arc(flight, route.profile, positions, label)
				flight = null
		if flight == null and state._launched and state.route == route:
			flight_index = state._step_index
			flight = route.steps[flight_index]
			positions = PackedVector2Array([enemy.global_position])
			flights += 1
	await physics_frames(2)

	var profile := enemy.get_movement_profile()
	var cell := arena.pathfinder().standing_cell(profile, enemy.global_position)
	check(events.finished and not events.failed,
			"%s: navigation did not finish (%s after %d frames)" % [label, state.last_failure, frames])
	check(state.replan_count == 0, "%s: %d replans (%s)" % [label, state.replan_count, state.last_failure])
	check(enemy.is_on_floor() and cell == goal, "%s: stands on %s, goal %s" % [label, cell, goal])
	check_near(enemy.global_position.x, route.end_position.x, 0.5, "%s: final x" % label)
	check(flights == route.flight_count(), "%s: flew %d of %d flights" % [label, flights, route.flight_count()])
	arena.queue_free()
	await physics_frames(1)


func _check_arc(step: NavStep, profile: MovementProfile, positions: PackedVector2Array, label: String) -> void:
	var arc := step.arc(profile)
	var kind: String = NavStep.Type.keys()[step.type]
	if not check(positions.size() == arc.size(),
			"%s: %s %s->%s landed after %d ticks, planned %d" % [label, kind, step.from_cell, step.to_cell,
			positions.size() - 1, arc.size() - 1]):
		return
	for tick in arc.size():
		if positions[tick].distance_to(arc[tick]) > ARC_TOLERANCE:
			check(false, "%s: %s %s->%s off its arc at tick %d: %s vs planned %s" % [label, kind, step.from_cell,
					step.to_cell, tick, positions[tick], arc[tick]])
			return


## Launches a tester standing on cell with velocity (holding the horizontal
## part, as the follower does) and compares every tick with JumpTrajectory.
func _compare_flight(arena: NavArena, cell: Vector2i, radius: float, velocity: Vector2, landing_drop: float,
		label: String) -> void:
	var enemy := arena.spawn(TESTER_SCENE, cell, radius)
	enemy.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 10:
		await get_tree().physics_frame
		enemy.velocity.x = 0.0
	var profile := enemy.get_movement_profile()
	var model := JumpTrajectory.simulate(profile, velocity, TILE_SIZE * 0.5, JumpTrajectory.MAX_TICKS, landing_drop)
	if not check(model.landing_tick > 0 and not model.borderline, "%s: the model never lands or is borderline" % label):
		enemy.queue_free()
		return

	await get_tree().physics_frame
	var start := enemy.global_position
	enemy.velocity = velocity
	var worst := 0.0
	var worst_tick := 0
	var floor_before_landing := false
	for tick in range(1, model.landing_tick + 1):
		await get_tree().physics_frame
		var error := (enemy.global_position - start).distance_to(model.positions[tick])
		if error > worst:
			worst = error
			worst_tick = tick
		if tick < model.landing_tick and tick >= maxi(model.leave_tick, 1) and enemy.is_on_floor():
			floor_before_landing = true
		enemy.velocity.x = velocity.x
	check(worst <= MODEL_TOLERANCE, "%s: engine and model differ by %.3f px at tick %d" % [label, worst, worst_tick])
	check(not floor_before_landing, "%s: the engine touched the floor before the model's landing" % label)
	check(enemy.is_on_floor(), "%s: the engine is not on the floor on the model's landing tick %d" % [
			label, model.landing_tick])
	enemy.queue_free()
	await get_tree().physics_frame
