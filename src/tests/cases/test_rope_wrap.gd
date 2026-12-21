extends "res://tests/cases/rope_test.gd"

const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"
var _layer: TileMapLayer
var _clear := true
var _kinematic := false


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
