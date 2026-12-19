extends TrialsTest

const S := "S"
const G := "G"


func test_flat_walk_is_one_walk_step() -> void:
	var arena := NavArena.create(self, [
		"S........G",
		"##########",
	])
	var route := _route(arena, MovementProfile.new(), S, G)
	if not check(route.status == NavRoute.Status.OK, "no route on a flat floor: " + str(route)):
		return
	check(route.steps.size() == 1 and route.steps[0].type == NavStep.Type.WALK, "expected one walk step: " + str(route))
	check_near(route.duration(), 9 * 16 / 160.0, 0.001, "walk duration is distance / speed")


func test_step_up_one_to_four_cells() -> void:
	for height in range(1, 6):
		var rows: Array = []
		rows.append("......G")
		for i in height:
			rows.append("......#")
		rows[rows.size() - 1] = "S.....#"
		rows.append("#######")
		var arena := NavArena.create(self, rows)
		var route := _route(arena, MovementProfile.new(), S, G)
		if height <= 4:
			if check(route.status == NavRoute.Status.OK, "no route up a %d cell step" % height):
				check(route.flight_count() == 1 and _has(route, NavStep.Type.JUMP),
						"a %d cell step needs one jump: %s" % [height, route])
				_check_arcs_clear(arena, route, "step %d" % height)
		else:
			check(route.status == NavRoute.Status.UNREACHABLE,
					"a 5 cell step is higher than a jump: " + str(route))
		arena.free()


func test_gap_just_inside_and_just_outside_jump_range() -> void:
	var inside := NavArena.create(self, [
		"S.........G",
		"###.......#",
	])
	var route := _route(inside, MovementProfile.new(), S, G)
	if check(route.status == NavRoute.Status.OK, "8 cell jump across a 7 cell gap not found"):
		check(route.flight_count() == 1 and _has(route, NavStep.Type.JUMP), "expected one jump: " + str(route))
		_check_arcs_clear(inside, route, "gap 7")
	inside.free()

	var outside := NavArena.create(self, [
		"S..........G",
		"###........#",
	])
	route = _route(outside, MovementProfile.new(), S, G)
	check(route.status == NavRoute.Status.UNREACHABLE, "a 9 cell jump should be out of range: " + str(route))


func test_ceiling_blocks_the_direct_arc() -> void:
	var arena := NavArena.create(self, [
		"...............",
		"...........G...",
		"#######....#...",
		"...........#...",
		"S..........#...",
		"###############",
	])
	var route := _route(arena, MovementProfile.new(), S, G)
	if not check(route.status == NavRoute.Status.OK, "no route around the roof: " + str(route)):
		return
	_check_arcs_clear(arena, route, "roof")
	for step in route.steps:
		if step.type == NavStep.Type.JUMP:
			check(step.from_cell.x >= 7, "jump launched under the roof from %s" % step.from_cell)


func test_drop_from_a_ledge() -> void:
	var arena := NavArena.create(self, [
		"###........",
		"S..........",
		"###........",
		"...........",
		"...........",
		"........G..",
		"###########",
	])
	var route := _route(arena, MovementProfile.new(), S, G)
	if not check(route.status == NavRoute.Status.OK, "no route down from the ledge: " + str(route)):
		return
	check(_has(route, NavStep.Type.DROP), "expected a walk-off drop: " + str(route))
	for step in route.steps:
		if step.type == NavStep.Type.DROP:
			check(step.launch_velocity.y == 0.0, "a drop starts with no vertical speed")
			check(absf(step.launch_velocity.x) <= 160.0 + 0.01, "drop faster than the run speed")
	_check_arcs_clear(arena, route, "drop")


func test_body_too_tall_for_a_low_corridor() -> void:
	var arena := NavArena.create(self, [
		"###############",
		"#...#######...#",
		"#...#######...#",
		"#S...........G#",
		"###############",
	])
	var small := _route(arena, MovementProfile.new(), S, G)
	check(small.status == NavRoute.Status.OK, "a 14 px body fits the 16 px corridor: " + str(small))

	var tall := MovementProfile.new()
	tall.shape = MovementProfile.Shape.BOX
	tall.body_size = Vector2(12.0, 24.0)
	var blocked := _route(arena, tall, S, G)
	check(blocked.status == NavRoute.Status.UNREACHABLE, "a 24 px body must not fit the corridor: " + str(blocked))
	var graph := arena.pathfinder().graph_for(tall)
	check(graph.is_standable(arena.cell(S)) and not graph.is_standable(arena.cell(S) + Vector2i(4, 0)),
			"the tall body stands in the rooms but not in the corridor")


func test_unreachable_goal_gives_partial_route() -> void:
	var arena := NavArena.create(self, [
		".........G",
		".........#",
		".........#",
		".........#",
		".........#",
		".........#",
		"S........#",
		"##########",
	])
	var profile := MovementProfile.new()
	var strict := _route(arena, profile, S, G)
	check(strict.status == NavRoute.Status.UNREACHABLE, "the pillar is too high: " + str(strict))
	var partial := _route(arena, profile, S, G, true)
	if check(partial.status == NavRoute.Status.PARTIAL, "expected a partial route: " + str(partial)):
		check(partial.end_cell == Vector2i(8, 6), "partial route should end next to the pillar, got %s" % partial.end_cell)
		check(partial.goal_cell == arena.cell(G), "goal cell is still the requested one")


func test_negative_and_positive_coordinates() -> void:
	var arena := NavArena.create(self, [
		"...................................",
		"S.......................G..........",
		"######.....######....######........",
		"...................................",
	], Vector2i(-20, -2), Vector2(-2.0, 0.0))
	var route := _route(arena, MovementProfile.new(), S, G)
	if not check(route.status == NavRoute.Status.OK, "no route across the origin: " + str(route)):
		return
	check(route.start_cell == Vector2i(-20, -1) and route.end_cell == Vector2i(4, -1), "cells: " + str(route))
	check_near(route.end_position.x, arena.center(arena.cell(G)).x, 0.01, "end x follows the tile map offset")
	check_near(route.start_position.x, arena.center(arena.cell(S)).x, 0.01, "start x follows the tile map offset")
	check(route.flight_count() >= 2, "two gaps need two flights: " + str(route))
	_check_arcs_clear(arena, route, "origin")


func test_ramp_is_walked() -> void:
	var arena := NavArena.create(self, [
		".....R.....",
		"...../#\\...",
		"S.../###\\.G",
		"###########",
	])
	var profile := MovementProfile.new()
	var route := _route(arena, profile, S, "R")
	if not check(route.status == NavRoute.Status.OK, "no route up the ramp: " + str(route)):
		return
	var last := route.steps[route.steps.size() - 1]
	check(last.type == NavStep.Type.WALK, "a slope cell is reached by walking: " + str(route))
	var graph := arena.pathfinder().graph_for(profile)
	check(_edge_move(graph, Vector2i(3, 2), Vector2i(4, 1)) == NavStep.Type.WALK, "ramp foot walks up")
	check(_edge_move(graph, Vector2i(4, 1), Vector2i(3, 2)) == NavStep.Type.WALK, "ramp foot walks down")
	check(_edge_move(graph, Vector2i(7, 0), Vector2i(8, 1)) == NavStep.Type.WALK, "far side walks down")
	check(_route(arena, profile, S, G).status == NavRoute.Status.OK, "no route over the hill")


func test_start_snaps_to_floor_below_when_airborne() -> void:
	var arena := NavArena.create(self, [
		"..........",
		"..........",
		"..........",
		"S........G",
		"##########",
	])
	var profile := MovementProfile.new()
	var above := arena.center(arena.cell(S) + Vector2i(0, -3))
	var route := arena.pathfinder().find_route(profile, above, arena.center(arena.cell(G)))
	check(route.status == NavRoute.Status.OK and route.start_cell == arena.cell(S),
			"an airborne body plans from the floor below it: " + str(route))


func test_goal_in_the_air_snaps_to_floor_below() -> void:
	var arena := NavArena.create(self, [
		"..........",
		".........P",
		"..........",
		"S.........",
		"##########",
	])
	var profile := MovementProfile.new()
	var route := _route(arena, profile, S, "P")
	check(route.status == NavRoute.Status.OK and route.goal_cell == Vector2i(9, 3),
			"a goal in the air snaps to the floor under it: " + str(route))


func test_goal_with_no_floor_near_it_is_not_snapped_to_cell_minus_one() -> void:
	var arena := NavArena.create(self, [
		"......",
		".S....",
		"######",
	], Vector2i(-2, -2))
	var profile := MovementProfile.new()
	var far := arena.center(arena.cell(S) + Vector2i(40, -20))
	var route := _route(arena, profile, S, S)
	check(route.status == NavRoute.Status.OK and route.start_cell == Vector2i(-1, -1), "staging: S is a floor cell at (-1, -1)")
	route = arena.pathfinder().find_route(profile, arena.pathfinder().standing_position(profile, arena.cell(S)), far)
	check(route.status == NavRoute.Status.NO_GOAL, "nothing to stand on near the goal: " + str(route))
	check(arena.pathfinder().goal_cell_for(profile, far) == Pathfinder.NO_CELL, "and no goal cell for it")


func test_flipped_slope_tiles_keep_their_slope() -> void:
	var tile_map: TileMapLayer = load(NavArena.TILE_MAP_SCENE).instantiate()
	tile_map.clear()
	tile_map.set_cell(Vector2i(0, 0), NavArena.SLOPE_UP_RIGHT[0], NavArena.SLOPE_UP_RIGHT[1], TileSetAtlasSource.TRANSFORM_FLIP_H)
	tile_map.set_cell(Vector2i(2, 0), NavArena.SLOPE_UP_LEFT[0], NavArena.SLOPE_UP_LEFT[1], TileSetAtlasSource.TRANSFORM_FLIP_H)
	tile_map.set_cell(Vector2i(4, 0), NavArena.SLOPE_UP_RIGHT[0], NavArena.SLOPE_UP_RIGHT[1], TileSetAtlasSource.TRANSFORM_FLIP_V)
	var snapshot := TileSnapshot.from_tile_map(tile_map)
	check(snapshot.kind_at(Vector2i(0, 0)) == TileSnapshot.Kind.SLOPE_UP_LEFT, "a mirrored right ramp rises left")
	check(snapshot.kind_at(Vector2i(2, 0)) == TileSnapshot.Kind.SLOPE_UP_RIGHT, "a mirrored left ramp rises right")
	check(snapshot.kind_at(Vector2i(4, 0)) == TileSnapshot.Kind.PARTIAL, "an upside down ramp is no floor")
	tile_map.free()


func test_weightless_profile_does_not_hang_the_fall_model() -> void:
	var profile := MovementProfile.new()
	profile.gravity = 0.0
	check(JumpTrajectory.fall_ticks(profile, 32.0) >= JumpTrajectory.MAX_TICKS, "without gravity nothing falls in time")
	check(JumpTrajectory.solve(profile, Vector2(48.0, 32.0), 8.0) == null, "and no drop is planned")


func test_graph_built_in_background() -> void:
	var arena := NavArena.create(self, [
		"S........G",
		"##########",
	], Vector2i.ZERO, Vector2.ZERO, true)
	var profile := MovementProfile.new()
	var route := _route(arena, profile, S, G)
	check(route.status == NavRoute.Status.NOT_READY, "first query starts the build and is not ready yet")
	var frames := 0
	while not arena.pathfinder().is_ready_for(profile) and frames < 600:
		await get_tree().physics_frame
		frames += 1
	route = _route(arena, profile, S, G)
	check(route.status == NavRoute.Status.OK, "route once the background build finished: " + str(route))


func _route(arena: NavArena, profile: MovementProfile, from: String, to: String, partial := false) -> NavRoute:
	var pathfinder := arena.pathfinder()
	var start := pathfinder.standing_position(profile, arena.cell(from))
	return pathfinder.find_route(profile, start, arena.center(arena.cell(to)), partial)


func _edge_move(graph: PlatformGraph, from: Vector2i, to: Vector2i) -> int:
	var node := graph.node_at(from)
	var target := graph.node_at(to)
	if node < 0 or target < 0:
		return -1
	for edge in range(graph.edge_first[node], graph.edge_first[node + 1]):
		if graph.edge_to[edge] == target:
			return graph.edge_move[edge]
	return -1


func _has(route: NavRoute, type: NavStep.Type) -> bool:
	for step in route.steps:
		if step.type == type:
			return true
	return false


func _check_arcs_clear(arena: NavArena, route: NavRoute, label: String) -> void:
	var radius := route.profile.radius()
	for step in route.steps:
		if not step.is_flight():
			continue
		var arc := step.arc(route.profile)
		var rolling_until := 0
		if step.type == NavStep.Type.DROP:
			rolling_until = JumpTrajectory.simulate(route.profile, step.launch_velocity, step.ledge_distance,
					step.ticks, step.target.y - step.launch_position.y).leave_tick
		for i in range(1, arc.size()):
			var a := arena.tile_map.to_local(arc[i - 1])
			var b := arena.tile_map.to_local(arc[i])
			var samples := maxi(1, ceili(a.distance_to(b) / 0.5))
			for s in samples + 1:
				var point := a.lerp(b, float(s) / samples)
				var tolerance := 0.4 if i <= rolling_until and s > 0 and s < samples else 0.05
				var hit := _solid_overlap(arena, point, radius - tolerance)
				if hit != Vector2i(-99999, -99999):
					check(false, "%s: %s arc %s->%s overlaps solid cell %s at tick %d" % [
							label, NavStep.Type.keys()[step.type], step.from_cell, step.to_cell, hit, i])
					return


func _solid_overlap(arena: NavArena, point: Vector2, radius: float) -> Vector2i:
	var first := arena.tile_map.local_to_map(point - Vector2(radius, radius))
	var last := arena.tile_map.local_to_map(point + Vector2(radius, radius))
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if not arena.is_solid(cell):
				continue
			var center := arena.tile_map.map_to_local(cell)
			var nearest := point.clamp(center - Vector2(8, 8), center + Vector2(8, 8))
			if nearest.distance_to(point) < radius:
				return cell
	return Vector2i(-99999, -99999)
