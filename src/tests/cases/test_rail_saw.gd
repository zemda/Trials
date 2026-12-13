extends TrapTest

const SCENE := preload("res://nodes/environment/traps/rail_saw/rail_saw.tscn")
const AWAY := Vector2(900.0, -500.0)
const CHEST := Vector2(0.0, 13.0)
const L_SHAPE := [Vector2(0.0, 0.0), Vector2(200.0, 0.0), Vector2(200.0, 100.0)]


func _park_player() -> void:
	held = ORIGIN + AWAY


func _local(saw: RailSaw) -> Vector2:
	return saw.blade_position() - saw.global_position


func _saw(props: Dictionary = {}) -> RailSaw:
	var all := {"points": PackedVector2Array(L_SHAPE), "speed": 150.0}
	all.merge(props, true)
	return add_trap(SCENE, Vector2.ZERO, all) as RailSaw


func _distance_to_polyline(point: Vector2, line: Array, closed: bool) -> float:
	var best := 1e9
	var count := line.size() if closed else line.size() - 1
	for i in count:
		var closest := Geometry2D.get_closest_point_to_segment(point, line[i], line[(i + 1) % line.size()])
		best = minf(best, point.distance_to(closest))
	return best


func test_it_follows_its_points_and_bounces_at_the_ends() -> void:
	await arena_begin()
	var saw := _saw()
	_park_player()
	var worst := 0.0
	var nearest_end := 1e9
	var nearest_start := 1e9
	var far_end := Vector2(200.0, 100.0)
	for i in int(saw.cycle_length() / 150.0 * 60.0) + 5:
		await step(1)
		var at := _local(saw)
		worst = maxf(worst, _distance_to_polyline(at, L_SHAPE, false))
		nearest_end = minf(nearest_end, at.distance_to(far_end))
		nearest_start = minf(nearest_start, at.distance_to(Vector2.ZERO))
	check(worst < 1.0, "never more than %.2f px off the rail" % worst)
	check(nearest_end < 1.0, "it reached the far end (%.2f px)" % nearest_end)
	check(nearest_start < 3.0, "and came back to the start (%.2f px)" % nearest_start)
	await arena_end()


func test_it_moves_at_its_speed() -> void:
	await arena_begin()
	var saw := _saw({"speed": 120.0})
	_park_player()
	await step(2)
	var start := saw.tick_count()
	var from := _local(saw)
	await step(60)
	var travelled := _local(saw).distance_to(from)
	check_near(travelled, 120.0 * float(saw.tick_count() - start) / 60.0, 0.5, "it covered %.1f px" % travelled)
	await arena_end()


func test_a_loop_keeps_going_round() -> void:
	await arena_begin()
	var saw := _saw({"loop": true})
	_park_player()
	await step(2)
	var laps := saw.lap_ticks()
	var first := _local(saw)
	var first_tick := saw.tick_count()
	await step(laps)
	var after := _local(saw)
	check(first.distance_to(after) < 3.0, "after one lap it is back (%.2f px)" % first.distance_to(after))
	var worst := 0.0
	for i in laps:
		await step(1)
		worst = maxf(worst, _distance_to_polyline(_local(saw), L_SHAPE, true))
	check(worst < 1.0, "the closing side is on the rail too (%.2f px)" % worst)
	check(saw.tick_count() > first_tick + laps, "it ran on")
	await arena_end()


func test_the_blade_kills() -> void:
	await arena_begin()
	var saw := _saw()
	var died := false
	for i in 120:
		held = saw.blade_position() + CHEST
		await step(1)
		if deaths > 0:
			died = true
			break
	check(died, "touching the blade killed the player")
	await arena_end()


func test_the_rail_and_the_space_beside_the_blade_do_not_kill() -> void:
	await arena_begin()
	var saw := _saw({"speed": 200.0})
	held = ORIGIN + Vector2(100.0, -40.0) + CHEST
	await step(int(saw.cycle_length() / 200.0 * 60.0) + 10)
	check(deaths == 0, "40 px above the rail the blade passes harmlessly")
	held = ORIGIN + Vector2(100.0, 0.0) + Vector2(0.0, 80.0)
	await step(200)
	check(deaths == 0, "below the rail nothing happens")
	var path_away := saw.point_at_distance(saw.route_length())
	var shape: CircleShape2D = saw.get_node("Blade/HazardArea/CollisionShape2D").shape
	check(shape.radius < saw.blade_radius, "the hit circle %.1f is under the drawn %.1f" % [shape.radius, saw.blade_radius])
	check(path_away.is_equal_approx(Vector2(200.0, 100.0)), "the route ends where the last point is")
	await arena_end()


func test_a_respawn_restarts_the_route() -> void:
	await arena_begin()
	var saw := _saw({"phase": 0.2})
	_park_player()
	await step(100)
	var early := _local(saw)
	release_hold()
	player().die()
	await wait_for_respawn()
	check(saw.tick_count() < 100, "the counter started over (%d)" % saw.tick_count())
	var expected := saw.point_at_distance(saw.distance_at(float(saw.tick_count())))
	check(_local(saw).distance_to(expected) < 0.01, "and the blade is where its tick says")
	check(early.distance_to(_local(saw)) > 1.0, "not where it was before dying")
	await arena_end()


func test_a_deactivated_saw_is_harmless_and_still() -> void:
	await arena_begin()
	var saw := _saw()
	for i in 120:
		held = saw.blade_position() + CHEST
		await step(1)
		if deaths > 0:
			break
	await wait_for_respawn()
	deaths = 0
	saw.set_active(false)
	await step(2)
	var at := _local(saw)
	held = saw.blade_position() + CHEST
	await step(200)
	check(deaths == 0, "an inactive saw never hurt")
	check(_local(saw).is_equal_approx(at), "and did not move")
	saw.set_active(true)
	held = ORIGIN + Vector2(100.0, 0.0) + CHEST
	await step(200)
	check(deaths > 0, "it works again when switched back on")
	await arena_end()


func test_a_path_child_defines_the_rail() -> void:
	await arena_begin()
	var saw: RailSaw = SCENE.instantiate()
	var path := Path2D.new()
	path.curve = Curve2D.new()
	path.curve.add_point(Vector2(0.0, 0.0))
	path.curve.add_point(Vector2(0.0, 120.0))
	path.position = Vector2(50.0, 0.0)
	saw.add_child(path)
	saw.speed = 100.0
	level.add_child(saw)
	saw.global_position = ORIGIN
	_nodes.append(saw)
	_park_player()
	var worst := 0.0
	for i in 150:
		await step(1)
		var at := saw.blade_position() - ORIGIN
		worst = maxf(worst, absf(at.x - 50.0))
		check(at.y > -1.0 and at.y < 121.0, "it stays within the path (y %.1f)" % at.y)
	check(worst < 0.5, "it follows the Path2D (%.2f px off)" % worst)
	await arena_end()


func test_it_throws_sparks_where_it_passes_a_wall() -> void:
	await arena_begin()
	box(Rect2(-40.0, 12.0, 400.0, 20.0))
	var saw := _saw({"points": PackedVector2Array([Vector2(0.0, 0.0), Vector2(200.0, 0.0)])})
	_park_player()
	await step(120)
	check(saw.spark_bursts > 3, "sparks flew near the floor (%d)" % saw.spark_bursts)
	var clear := _saw({"points": PackedVector2Array([Vector2(0.0, -400.0), Vector2(200.0, -400.0)])})
	await step(120)
	check(clear.spark_bursts == 0, "none in open air")
	await arena_end()
