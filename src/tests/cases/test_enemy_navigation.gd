extends TrialsTest
## Benchmark of enemy navigation: can an enemy plan a route between two places
## it can stand on, and does it then actually get there?
##
## For every level a fixed, seeded set of start/goal pairs is drawn from the
## standable cells of the tile map. One pathfinding test enemy per pair is
## spawned at the start and told to walk to the goal; all of them run at once.
## The numbers are reported as metrics so two implementations can be compared
## on identical pairs. Some pairs are truly unreachable (walls, gaps too wide),
## so "planned" below 100 % is expected; "arrived of planned" is the figure that
## shows whether routes the planner promised can be executed.
##
## Contract with the enemy code: the default FSM state of test_for_pf.tscn has
## move_to(destination: Vector2) -> bool, true when a route was found.

const TESTER_SCENE := "res://nodes/enemy/test_for_pf/test_for_pf.tscn"
const LEVELS := {
	"level01": "res://levels/level01/Level01.tscn",
	"level02": "res://levels/level02/Level02.tscn",
	"level03": "res://levels/level03/Level03.tscn",
	"level04": "res://levels/level04/Level04.tscn",
	"test_lvl": "res://levels/testing_level/test_lvl.tscn",
}
const PAIRS_PER_LEVEL := 60
const MAX_DX_CELLS := 22
const MAX_DY_CELLS := 9
const TIMEOUT_FRAMES := 900 # 15 s of game time
const ARRIVE_TOLERANCE_X := 10.0
const ARRIVE_TOLERANCE_Y := 12.0
const SEED := 20261218


func test_navigation_level01() -> void:
	await _benchmark("level01")


func test_navigation_level02() -> void:
	await _benchmark("level02")


func test_navigation_level03() -> void:
	await _benchmark("level03")


func test_navigation_level04() -> void:
	await _benchmark("level04")


func test_navigation_test_lvl() -> void:
	await _benchmark("test_lvl")


func _benchmark(level_key: String) -> void:
	var level := await load_level(LEVELS[level_key])
	var manager: PathfinderManager = level.get_node_or_null("Pathfinder")
	if not check(manager != null, "level has no Pathfinder node"):
		return

	var tile_map: TileMapLayer = manager.tile_map
	var standable := _standable_cells(tile_map)
	if not check(standable.size() >= 2, "level has fewer than two standable cells"):
		return

	var pairs := _draw_pairs(standable, level_key)
	var scene: PackedScene = load(TESTER_SCENE)
	var runs: Array[Dictionary] = []

	for pair in pairs:
		var enemy: Enemy = scene.instantiate()
		enemy.debug_draw = false
		level.add_child(enemy)
		enemy.global_position = _cell_center(tile_map, pair.start)
		manager.register_character(enemy)
		runs.append({"enemy": enemy, "goal": _cell_center(tile_map, pair.goal), "planned": false,
				"arrived": false, "frames": 0, "cells": pair})

	# Let every enemy settle on the floor before it is given a destination.
	await physics_frames(20)

	for run in runs:
		run.planned = run.enemy.fsm.current_state.move_to(run.goal)

	for frame in TIMEOUT_FRAMES:
		await get_tree().physics_frame
		var pending := false
		for run in runs:
			if not run.planned or run.arrived:
				continue
			if _is_at(run.enemy, run.goal):
				run.arrived = true
				run.frames = frame + 1
			else:
				pending = true
		if not pending:
			break

	var planned := 0
	var arrived := 0
	var frames_total := 0
	var failed_examples: Array[String] = []
	for run in runs:
		if run.planned:
			planned += 1
			if run.arrived:
				arrived += 1
				frames_total += run.frames
			elif failed_examples.size() < 8:
				failed_examples.append("%s->%s" % [run.cells.start, run.cells.goal])
		run.enemy.queue_free()
	manager.unregister_characters()

	metric("pairs", pairs.size())
	metric("planned", planned)
	metric("arrived", arrived)
	metric("planned_pct", snappedf(100.0 * planned / pairs.size(), 0.1))
	metric("arrived_of_planned_pct", snappedf(100.0 * arrived / maxi(planned, 1), 0.1))
	metric("mean_seconds_to_arrive", snappedf(frames_total / 60.0 / maxi(arrived, 1), 0.01))
	metric("planned_but_not_arrived_examples", ", ".join(failed_examples))


func _is_at(enemy: Enemy, goal: Vector2) -> bool:
	return enemy.is_on_floor() \
			and absf(enemy.global_position.x - goal.x) <= ARRIVE_TOLERANCE_X \
			and absf(enemy.global_position.y - goal.y) <= ARRIVE_TOLERANCE_Y


func _cell_center(tile_map: TileMapLayer, cell: Vector2i) -> Vector2:
	return tile_map.to_global(tile_map.map_to_local(cell))


## Free cells with a solid cell below and a free cell above.
func _standable_cells(tile_map: TileMapLayer) -> Array[Vector2i]:
	var solid := {}
	for cell in tile_map.get_used_cells():
		solid[cell] = true

	var cells: Array[Vector2i] = []
	for cell: Vector2i in solid:
		var above := cell + Vector2i.UP
		if not solid.has(above) and not solid.has(above + Vector2i.UP):
			cells.append(above)
	cells.sort()
	return cells


func _draw_pairs(standable: Array[Vector2i], level_key: String) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + level_key.hash()

	var pairs: Array[Dictionary] = []
	var attempts := 0
	while pairs.size() < PAIRS_PER_LEVEL and attempts < PAIRS_PER_LEVEL * 200:
		attempts += 1
		var start := standable[rng.randi_range(0, standable.size() - 1)]
		var goal := standable[rng.randi_range(0, standable.size() - 1)]
		var delta := goal - start
		if start == goal or absi(delta.x) > MAX_DX_CELLS or absi(delta.y) > MAX_DY_CELLS:
			continue
		if absi(delta.x) + absi(delta.y) < 3:
			continue
		pairs.append({"start": start, "goal": goal})
	return pairs
