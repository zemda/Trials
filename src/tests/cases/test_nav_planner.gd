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


func _route(arena: NavArena, profile: MovementProfile, from: String, to: String, partial := false) -> NavRoute:
	var pathfinder := arena.pathfinder()
	var start := pathfinder.standing_position(profile, arena.cell(from))
	return pathfinder.find_route(profile, start, arena.center(arena.cell(to)), partial)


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
