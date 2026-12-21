extends TrialsTest

const TESTER_SCENE := "res://nodes/enemy/test_for_pf/test_for_pf.tscn"
const S := "S"
const G := "G"
const SMALL_RADIUS := 5.0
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


func test_walks_a_flat_floor() -> void:
	await _follow(FLAT, "flat")


func test_jumps_the_widest_gap() -> void:
	await _follow(GAP, "gap")
	await _follow(GAP, "gap small", SMALL_RADIUS)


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
