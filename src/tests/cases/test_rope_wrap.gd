extends "res://tests/cases/rope_test.gd"

const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"
const STEP := 1.0 / 60.0

var _layer: TileMapLayer
var _clear := true
var _kinematic := false
var _bend_counts: Array[int] = []


func test_swing_wraps_and_unwraps_a_corner() -> void:
	await build_arena(40)
	await _add_tiles(_block(Vector2i(2, 6), Vector2i(9, 9)))
	await attach_at_bottom()
	var corner := _at(Vector2(32, 160))
	var wraps := 0
	var unwraps := 0
	var bend_error := 0.0
	var worst_jump := 0.0
	var top_speed := 0.0
	var worst_link := 0.0
	var off_path := 0.0
	var previous_bends := 0
	var previous_speed := swinger.velocity.length()
	for tick in 900:
		pump()
		await physics_frames(1)
		var bends := rope.bend_points()
		var speed := swinger.velocity.length()
		if bends.size() != previous_bends:
			if bends.size() > previous_bends:
				wraps += 1
				bend_error = maxf(bend_error, bends[0].distance_to(corner))
			else:
				unwraps += 1
			worst_jump = maxf(worst_jump, absf(speed - previous_speed))
		previous_bends = bends.size()
		previous_speed = speed
		top_speed = maxf(top_speed, speed)
		worst_link = maxf(worst_link, _free_link_error())
		off_path = maxf(off_path, _held_off_path())
		_check_clear()
	stop_pumping()
	metric("wraps", wraps)
	metric("unwraps", unwraps)
	metric("bend_off_corner_px", snappedf(bend_error, 0.01))
	metric("speed_change_at_wrap_px_s", snappedf(worst_jump, 0.1))
	metric("top_speed_px_s", snappedf(top_speed, 0.1))
	metric("max_free_link_error_pct", snappedf(worst_link * 100.0, 0.001))
	metric("held_link_off_path_px", snappedf(off_path, 0.001))
	check(wraps >= 2, "the swing wrapped the corner only %d times" % wraps)
	check(unwraps >= 2, "the rope unwrapped only %d times" % unwraps)
	check(bend_error <= 3.0, "the bend sat %.2f px from the corner" % bend_error)
	check(worst_jump <= 40.0, "the speed jumped by %.1f px/s at a wrap" % worst_jump)
	check(top_speed <= 800.0, "wrapping pumped the swing up to %.1f px/s" % top_speed)
	check(worst_link <= 0.005, "a free link changed length by %.2f %%" % (worst_link * 100.0))
	check(off_path <= 0.05, "a held link sat %.3f px off the bent rope" % off_path)
	check(_clear, "the rope or the player went into the block")
	check(rope.is_held(), "the player lost the rope")
	free_arena()


func test_two_corners_wind_and_unwind_in_order() -> void:
	await build_arena(60)
	await _add_tiles(_block(Vector2i(2, 6), Vector2i(5, 9)))
	await _hold_still()
	var bottom_left := _at(Vector2(32, 160))
	var bottom_right := _at(Vector2(96, 160))
	var hands := Vector2(0, 354)
	for waypoint in [Vector2(100, 200), Vector2(140, 150), Vector2(140, 60)]:
		hands = _drag(hands, waypoint)
	var bends := rope.bend_points()
	if check(bends.size() == 2, "two bends after going round two corners (got %d)" % bends.size()):
		check(bends[0].distance_to(bottom_left) <= 3.0, "first bend is the bottom-left corner (at %s)" % (bends[0] - arena.global_position))
		check(bends[1].distance_to(bottom_right) <= 3.0, "second bend is the bottom-right corner (at %s)" % (bends[1] - arena.global_position))
		var wrapped := anchor_position().distance_to(bends[0]) + bends[0].distance_to(bends[1])
		check(absf(rope.wrapped_length() - wrapped) <= 0.01, "wrapped length is the path through the bends (%.2f, expected %.2f)" % [rope.wrapped_length(), wrapped])
		check(absf(rope.wrapped_length() - (Vector2(32, 160).length() + 64.0)) <= 6.0, "wrapped length matches the corners (%.1f)" % rope.wrapped_length())
	_bend_counts.clear()
	for waypoint in [Vector2(140, 150), Vector2(100, 200), Vector2(0, 354)]:
		hands = _drag(hands, waypoint)
	for i in range(1, _bend_counts.size()):
		if not check(_bend_counts[i] <= _bend_counts[i - 1], "bends only go away while retracing (%s)" % [_bend_counts]):
			break
	check(_bend_counts.has(1), "passed through the one-bend state")
	check(rope.bend_points().is_empty(), "all bends gone back at the start")
	check(_clear, "the held rope passed through the block")
	free_arena()


func test_fast_hands_catch_a_peg_between_ticks() -> void:
	await build_arena(60)
	await _add_tiles([Vector2i(1, 9)])
	await _hold_still()
	_hold_at(Vector2(-100, 330))
	check(rope.bend_points().is_empty(), "no bend before the sweep")
	var space := rope.get_world_2d().direct_space_state
	check(not TileCorners.segment_blocked(space, 1, anchor_position(), _at(Vector2(100, 330))),
			"the end line misses the peg, so only the sweep can see it")
	_hold_at(Vector2(100, 330))
	var bends := rope.bend_points()
	if check(bends.size() == 1, "one bend after sweeping past the peg (got %d)" % bends.size()):
		check(bends[0].distance_to(_at(Vector2(16, 160))) <= 3.0, "the bend is the peg's bottom-left corner (at %s)" % (bends[0] - arena.global_position))
	_check_clear()
	check(_clear, "the held rope passed through the peg")
	free_arena()


func test_no_tunnelling_at_top_speed() -> void:
	for count in [60, 100]:
		await _slam_into_a_wall(count)


func _slam_into_a_wall(count: int) -> void:
	await build_arena(count)
	await attach_at_bottom()
	var top_speed := 0.0
	for tick in 480:
		pump()
		await physics_frames(1)
		top_speed = maxf(top_speed, swinger.velocity.length())
	var waited := 0
	while waited < 240 and not (swinger.velocity.x > 0.0 and hands_angle() > -2.0 and hands_angle() < 6.0):
		pump()
		await physics_frames(1)
		waited += 1
	stop_pumping()
	var hands := grip_position() - arena.global_position
	var wall_x := int(floor((hands.x + 60.0) / TILE_SIZE))
	var wall_y := int(floor(hands.y / TILE_SIZE))
	var cells: Array[Vector2i] = []
	for y in range(wall_y - 4, wall_y + 5):
		cells.append(Vector2i(wall_x, y))
	_place_tiles(cells)
	var speed_at_wall := swinger.velocity.length()
	var wall_left := arena.global_position.x + wall_x * TILE_SIZE
	var furthest := -INF
	var rebound := 0.0
	var worst_link := 0.0
	for tick in 300:
		await physics_frames(1)
		furthest = maxf(furthest, player_box(swinger).end.x)
		worst_link = maxf(worst_link, _free_link_error())
		if tick >= 10:
			rebound = maxf(rebound, swinger.velocity.length())
		_check_clear()
		_clear = _clear and swinger.global_position.is_finite()
	var key := "links_%d_" % count
	metric(key + "top_speed_px_s", snappedf(top_speed, 0.1))
	metric(key + "speed_into_wall_px_s", snappedf(speed_at_wall, 0.1))
	metric(key + "deepest_into_wall_px", snappedf(furthest - wall_left, 0.01))
	metric(key + "fastest_after_the_wall_px_s", snappedf(rebound, 0.1))
	metric(key + "max_link_error_after_the_wall_pct", snappedf(worst_link * 100.0, 0.001))
	check(top_speed >= 900.0, "%d links: the swing only reached %.1f px/s" % [count, top_speed])
	check(speed_at_wall >= 900.0, "%d links: the swing hit the wall at only %.1f px/s" % [count, speed_at_wall])
	check(furthest <= wall_left + 0.5, "%d links: the player went %.2f px into a one-tile wall" % [count, furthest - wall_left])
	check(rebound < speed_at_wall * 0.5, "%d links: the wall threw the player back at %.1f px/s" % [count, rebound])
	check(worst_link <= 0.1, "%d links: slamming into the wall stretched a link by %.1f %%" % [count, worst_link * 100.0])
	check(_clear, "%d links: the rope or the player went through the wall" % count)
	check(rope.is_held(), "%d links: the player lost the rope at the wall" % count)
	free_arena()


func test_bends_ride_a_moving_layer_and_go_with_its_tiles() -> void:
	await build_arena(60)
	await _add_tiles(_block(Vector2i(2, 6), Vector2i(5, 9)))
	await _hold_still()
	var hands := _drag(Vector2(0, 354), Vector2(100, 200))
	if not check(rope.bend_points().size() == 1, "set up: one bend (got %d)" % rope.bend_points().size()):
		free_arena()
		return
	var before := rope.bend_points()[0]
	var wrapped_before := rope.wrapped_length()
	_layer.position += Vector2(0.0, 8.0)
	_hold_at(hands)
	var bends := rope.bend_points()
	if check(bends.size() == 1, "the bend stays while its layer moves (got %d)" % bends.size()):
		check(bends[0].distance_to(before + Vector2(0.0, 8.0)) <= 0.01, "the bend moved with the layer (by %s)" % (bends[0] - before))
		check(absf(rope.wrapped_length() - anchor_position().distance_to(bends[0])) <= 0.01, "the wrapped length follows the moved bend")
		check(rope.wrapped_length() > wrapped_before, "the wrapped length grew as the corner moved away")
	_check_clear()
	for cell in _layer.get_used_cells():
		_layer.set_cell(cell, -1)
	_hold_at(hands)
	check(rope.bend_points().is_empty(), "the bend goes when its tiles are gone")
	check(is_zero_approx(rope.wrapped_length()), "nothing stays wrapped")
	check(_clear, "the held rope passed through the moved block")
	free_arena()


func test_wrapped_length_follows_a_first_bend_on_another_moving_layer() -> void:
	await build_arena(60)
	await _add_tiles(_block(Vector2i(4, 6), Vector2i(5, 9)))
	var first := _new_layer(_block(Vector2i(2, 6), Vector2i(3, 9)))
	await physics_frames(2)
	await _hold_still()
	var hands := Vector2(0, 354)
	for waypoint in [Vector2(100, 200), Vector2(140, 150)]:
		hands = _drag(hands, waypoint)
	if not check(rope.bend_points().size() == 2, "set up: a bend on each block (got %d)" % rope.bend_points().size()):
		free_arena()
		return
	first.position += Vector2(-8.0, 0.0)
	_hold_at(hands)
	var bends := rope.bend_points()
	var path := 0.0
	var previous := anchor_position()
	for bend in bends:
		path += previous.distance_to(bend)
		previous = bend
	check(bends.size() == 2, "both bends stay when only the first block moves (got %d)" % bends.size())
	check(absf(rope.wrapped_length() - path) <= 0.01, "the wrapped length is the path through the moved bend (%.2f, path %.2f)" % [rope.wrapped_length(), path])
	free_arena()


func _block(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			cells.append(Vector2i(x, y))
	return cells


func _add_tiles(cells: Array[Vector2i]) -> void:
	_place_tiles(cells)
	await physics_frames(2)


func _place_tiles(cells: Array[Vector2i]) -> void:
	_clear = true
	_kinematic = false
	_layer = _new_layer(cells)


func _new_layer(cells: Array[Vector2i]) -> TileMapLayer:
	var layer: TileMapLayer = load(TILE_MAP_SCENE).instantiate()
	layer.clear()
	layer.add_to_group("Wrappable")
	for cell in cells:
		layer.set_cell(cell, 1, Vector2i(0, 0))
	arena.add_child(layer)
	layer.update_internals()
	return layer


func _at(local: Vector2) -> Vector2:
	return arena.global_position + local


func _hold_still() -> void:
	await spawn_player(anchor_position() + Vector2(0.0, rope.max_held_length() + Rope.GRIP_HEIGHT))
	swinger.set_physics_process(false)
	swinger.get_node("FSM").process_mode = Node.PROCESS_MODE_DISABLED
	_kinematic = true
	rope.grab(swinger)


func _hold_at(hands: Vector2) -> void:
	swinger.global_position = _at(hands) + Vector2(0.0, Rope.GRIP_HEIGHT)
	rope.swing(0.0, 0.0, STEP)


func _drag(from: Vector2, to: Vector2) -> Vector2:
	var hands := from
	while hands.distance_to(to) > 0.5:
		hands = hands.move_toward(to, 6.0)
		_hold_at(hands)
		_bend_counts.append(rope.bend_points().size())
		_check_clear()
	return hands


func _check_clear() -> void:
	if not _clear or not is_instance_valid(_layer):
		return
	var path := rope.held_path() if rope.is_held() else PackedVector2Array()
	for i in range(path.size() - 1):
		if _segment_deep(path[i], path[i + 1]):
			_clear = false
	for point in rope.point_positions():
		if _is_deep_in_solid(point):
			_clear = false
	if rope.is_held() and not _kinematic and _box_in_solid(player_box(swinger).grow(-1.0)):
		_clear = false


func _free_link_error() -> float:
	return rope.max_link_error(true)


func _held_off_path() -> float:
	if not rope.is_held() or not rope.is_taut():
		return 0.0
	var path := rope.held_path()
	var worst := 0.0
	var held_links := mini(int(floor(rope.held_length() / rope.segment_spacing)), rope.segment_count)
	for i in range(1, held_links + 1):
		var point := rope.point_positions()[i]
		var nearest := INF
		for k in path.size() - 1:
			nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, path[k], path[k + 1])))
		worst = maxf(worst, nearest)
	return worst


func _segment_deep(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(int(a.distance_to(b) / 2.0), 1)
	for s in steps + 1:
		if _is_deep_in_solid(a.lerp(b, float(s) / steps)):
			return true
	return false


func _is_deep_in_solid(point: Vector2) -> bool:
	for offset in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
		if _layer.get_cell_source_id(_layer.local_to_map(_layer.to_local(point + offset))) == -1:
			return false
	return true


func _box_in_solid(box: Rect2) -> bool:
	var low := _layer.local_to_map(_layer.to_local(box.position))
	var high := _layer.local_to_map(_layer.to_local(box.end))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			if _layer.get_cell_source_id(Vector2i(x, y)) != -1:
				return true
	return false
