extends TrialsTest
## Enemies with different jump strength get different arcs, and so different
## routes: what one can climb or cross, another cannot.

const TESTER_SCENE := "res://nodes/enemy/test_for_pf/test_for_pf.tscn"
const TIMEOUT_FRAMES := 900
const WEAK := 250.0
const NORMAL := 375.0
const STRONG := 470.0


## A floor with a wall `height` cells high on its right; S on the floor, G on top.
func _step(height: int) -> Array:
	var rows: Array = ["......G"]
	for i in height:
		rows.append("......#")
	rows[rows.size() - 1] = "S.....#"
	rows.append("#######")
	return rows


## Two platforms `width` cells apart; S on the left one, G on the right one.
func _gap(width: int) -> Array:
	return ["S" + ".".repeat(width + 3) + "G.", "###" + ".".repeat(width) + "###"]


func _spawn(arena: NavArena, jump: float) -> Enemy:
	var enemy := arena.spawn(TESTER_SCENE, arena.cell("S"))
	enemy.jump_speed = jump
	return enemy


func _can_reach(rows: Array, jump: float) -> bool:
	var arena := NavArena.create(self, rows)
	var enemy := _spawn(arena, jump)
	await physics_frames(3)
	var route := arena.pathfinder().find_route(enemy.get_movement_profile(),
			enemy.global_position, arena.center(arena.cell("G")))
	var found := route.found() and not route.is_partial()
	arena.queue_free()
	await physics_frames(1)
	return found


func _highest_step(jump: float) -> int:
	var best := 0
	for height in range(1, 11):
		if await _can_reach(_step(height), jump):
			best = height
	return best


func _widest_gap(jump: float) -> int:
	var best := 0
	for width in range(1, 14):
		if await _can_reach(_gap(width), jump):
			best = width
	return best


## Lets the real body follow the route. Returns how high above its start it got,
## or -1 if it did not arrive.
func _follow(rows: Array, jump: float, label: String) -> float:
	var arena := NavArena.create(self, rows)
	var enemy := _spawn(arena, jump)
	await physics_frames(5)
	var state: EnemyMove = enemy.fsm.current_state
	var goal := arena.cell("G")
	var start_y := enemy.global_position.y
	var top_y := start_y
	var arrived := false
	if check(state.move_to(arena.center(goal)), "%s: no route (%s)" % [label, state.last_failure]):
		var frames := 0
		while state.is_navigating() and frames < TIMEOUT_FRAMES:
			await get_tree().physics_frame
			frames += 1
			top_y = minf(top_y, enemy.global_position.y)
		await physics_frames(2)
		var cell := arena.pathfinder().standing_cell(enemy.get_movement_profile(), enemy.global_position)
		arrived = check(enemy.is_on_floor() and cell == goal, "%s: stands on %s, goal %s" % [label, cell, goal])
		check(state.replan_count == 0, "%s: %d replans" % [label, state.replan_count])
	arena.queue_free()
	await physics_frames(1)
	return start_y - top_y if arrived else -1.0


func test_jump_strength_decides_what_an_enemy_can_reach() -> void:
	var steps := {}
	var gaps := {}
	for jump in [WEAK, NORMAL, STRONG]:
		steps[jump] = await _highest_step(jump)
		gaps[jump] = await _widest_gap(jump)
		metric("jump_%d_highest_step_cells" % int(jump), steps[jump])
		metric("jump_%d_widest_gap_cells" % int(jump), gaps[jump])

	check(steps[WEAK] == 2, "a 250 px/s jump clears 2 cells (got %d)" % steps[WEAK])
	check(steps[NORMAL] == 4, "the usual 375 px/s jump clears 4 cells (got %d)" % steps[NORMAL])
	check(steps[STRONG] == 6, "a 470 px/s jump clears 6 cells (got %d)" % steps[STRONG])
	check(gaps[NORMAL] == 7, "the usual jump crosses a 7 cell gap (got %d)" % gaps[NORMAL])
	check(gaps[WEAK] < gaps[NORMAL] and gaps[NORMAL] < gaps[STRONG],
			"a stronger jump crosses a wider gap (%d, %d, %d)" % [gaps[WEAK], gaps[NORMAL], gaps[STRONG]])


func test_real_bodies_fly_their_own_arcs() -> void:
	# The same 2 cell step, taken by all three: nobody needs more than a low hop.
	for jump in [WEAK, NORMAL, STRONG]:
		var rise := await _follow(_step(2), jump, "step 2 at %d" % int(jump))
		check(rise >= 32.0, "step 2 at %d: the body got up there (rose %.1f px)" % [int(jump), rise])

	# A 6 cell step: only the strong jumper has an arc that high, and its body flies it.
	check(not await _can_reach(_step(6), NORMAL), "the usual jump cannot take a 6 cell step")
	var high := await _follow(_step(6), STRONG, "step 6 at 470")
	check(high >= 6 * 16.0, "the strong jumper rose 6 cells (rose %.1f px)" % high)
	metric("strong_jump_rise_px", snappedf(high, 0.1))

	# The widest gap each one can plan is also one its body really crosses.
	for jump in [WEAK, STRONG]:
		var width := await _widest_gap(jump)
		var crossed := await _follow(_gap(width), jump, "gap %d at %d" % [width, int(jump)])
		check(crossed >= 0.0, "gap %d at %d: the body made it across" % [width, int(jump)])


func test_jump_and_speed_survive_a_respawn() -> void:
	var level: Node = await load_level("res://levels/level02/Level02.tscn")
	var enemy: Enemy = null
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is Enemy and node.is_in_group("storable"):
			enemy = node
			break
	if not check(enemy != null, "level 2 has an enemy"):
		return
	enemy.jump_speed = 470.0
	enemy.move_speed = 120.0
	var manager := get_tree().get_first_node_in_group("level_manager")
	manager._store_initial_level_state()
	manager._recreate_nodes()
	await physics_frames(30)
	var kept := false
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is Enemy and is_equal_approx(node.jump_speed, 470.0) and is_equal_approx(node.move_speed, 120.0):
			kept = true
			check_near(node.get_movement_profile().jump_speed, 470.0, 0.001, "the pathfinder plans with the new jump")
			check_near(node.get_movement_profile().run_speed, 120.0, 0.001, "and the new speed")
	check(kept, "the re-created enemy keeps its jump and speed")
