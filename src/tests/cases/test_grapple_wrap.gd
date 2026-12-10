extends TrialsTest
## Rope wrapping of the grappling hook, driven in isolation: a stub player is
## moved by hand (no input, no FSM, no physics integration) around hand-built
## tile blocks, and the bends the hook reports are checked after every step.
## The hook controller itself is the real GrapplingHook scene.

const HOOK_SCENE := "res://nodes/grappling_hook/GrapplingHook.tscn"
const ANCHOR_SCENE := "res://nodes/grappling_hook/anchor/GrappleAnchor.tscn"
const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"

# 4x4 block of cells 10..13, i.e. pixels 160..224 on both axes.
const BLOCK_TOP_RIGHT := Vector2(224, 160)
const BLOCK_BOTTOM_RIGHT := Vector2(224, 224)
const HOOK_POINT := Vector2(170, 100)


class StubPlayer extends CharacterBody2D:
	signal player_death

	func can_grapple() -> bool:
		return false


var _layer: TileMapLayer
var _stub: StubPlayer
var _hook: Node2D
var _anchor: Node2D
var _max_depth_violations := 0


func test_single_bend_at_corner() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	_move_to(Vector2(250, 140))
	check(_hook.get_bend_count() == 0, "no bend while the rope is free")
	_move_to(Vector2(250, 240))
	if check(_hook.get_bend_count() == 1, "one bend after moving past the corner (got %d)" % _hook.get_bend_count()):
		var bend: Vector2 = _hook.get_rope_points()[1]
		check(bend.distance_to(BLOCK_TOP_RIGHT) <= 3.0, "bend is at the tile corner, not on a face (at %s)" % bend)
		check(_hook.get_rope_points().size() == 3, "polyline is player, bend, hook")
		check(_hook.get_rope_points()[2].is_equal_approx(HOOK_POINT), "polyline ends at the hook")
		check(_hook._anchor.is_equal_approx(bend), "the pull target is the bend")
	_finish()


func test_unwrap_when_winding_flips() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	_move_to(Vector2(250, 140))
	_move_to(Vector2(250, 240))
	var bend: Vector2 = _hook.get_rope_points()[1]
	var stored_sign := signi(int(signf((bend - HOOK_POINT).cross(Vector2(250, 240) - bend))))
	var removed_at_y := -1.0
	var expected_y := -1.0
	var reappeared := false
	for y in range(240, 100, -4):
		var flipped := signi(int(signf((bend - HOOK_POINT).cross(Vector2(250, y) - bend)))) != stored_sign
		if flipped and expected_y < 0.0:
			expected_y = y
		_move_to(Vector2(250, y))
		if _hook.get_bend_count() == 0 and removed_at_y < 0.0:
			removed_at_y = y
		elif _hook.get_bend_count() > 0 and removed_at_y >= 0.0:
			reappeared = true
	check(removed_at_y > 0.0, "bend was removed when moving back")
	check(is_equal_approx(removed_at_y, expected_y), "bend removed in the first frame the winding flips (removed at y=%s, flip at y=%s)" % [removed_at_y, expected_y])
	check(not reappeared, "bend does not reappear after it was removed")
	_finish()


func test_two_bends_in_and_out_in_order() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	_move_to(Vector2(250, 140))
	_move_to(Vector2(250, 240))
	_move_to(Vector2(190, 250))
	var points: PackedVector2Array = _hook.get_rope_points()
	if check(_hook.get_bend_count() == 2, "two bends around two corners (got %d)" % _hook.get_bend_count()):
		check(points[1].distance_to(BLOCK_BOTTOM_RIGHT) <= 3.0, "newest bend is the bottom corner (at %s)" % points[1])
		check(points[2].distance_to(BLOCK_TOP_RIGHT) <= 3.0, "oldest bend is the top corner (at %s)" % points[2])
	# Back the way we came: the newest bend must go first.
	var counts: Array[int] = []
	for step in range(0, 61, 4):
		_move_to(Vector2(190 + step, 250 - step * 10.0 / 60.0))
	for y in range(240, 100, -4):
		_move_to(Vector2(250, y))
		counts.append(_hook.get_bend_count())
		if _hook.get_bend_count() == 1:
			var remaining: Vector2 = _hook.get_rope_points()[1]
			check(remaining.distance_to(BLOCK_TOP_RIGHT) <= 3.0, "the older bend is the one left (at %s)" % remaining)
	for i in range(1, counts.size()):
		check(counts[i] <= counts[i - 1], "bends only go away while retracing (%s)" % [counts])
	check(counts.has(1), "passed through the one-bend state")
	check(_hook.get_bend_count() == 0, "all bends removed at the end")
	_finish()


func test_fast_movement_still_bends() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	var pos := Vector2(192, 140)
	# 8 px per frame around the block: right, then down past both corners.
	while pos.x < 250:
		pos.x += 8
		_move_to(pos)
	while pos.y < 250:
		pos.y += 8
		_move_to(pos)
	while pos.x > 190:
		pos.x -= 8
		_move_to(pos)
	check(_hook.get_bend_count() == 2, "8 px/frame still gives two bends (got %d)" % _hook.get_bend_count())
	_finish()


func test_big_jump_wraps_several_corners_in_one_frame() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	_move_to(Vector2(190, 250))
	check(_hook.get_bend_count() == 2, "one 110 px jump gives two bends (got %d)" % _hook.get_bend_count())
	_finish()


func test_flat_wall_and_concave_corner_give_no_bend() -> void:
	await _setup_wall_on_floor()
	# Hook on the floor surface (where the real anchor lands) and 3 px inside it,
	# with a clear line from the player above: no bend either way.
	for hook_y in [160.0, 163.0]:
		_start(Vector2(240, 140), Vector2(200, hook_y))
		_move_to(Vector2(280, 140))
		check(_hook.get_bend_count() == 0, "hook at y=%s on the floor does not bend (got %d)" % [hook_y, _hook.get_bend_count()])
		# Sliding along the floor face with the rope grazing it.
		_move_to(Vector2(260, 159))
		check(_hook.get_bend_count() == 0, "rope grazing the flat floor at y=%s does not bend (got %d)" % [hook_y, _hook.get_bend_count()])
	# Over the wall: bends only on the wall's convex top corners, never in the
	# concave junction between wall and floor at (320..336, 160).
	_start(Vector2(290, 150), Vector2(350, 150))
	_move_to(Vector2(290, 150))
	var concave := [Vector2(320, 160), Vector2(336, 160)]
	var points: PackedVector2Array = _hook.get_rope_points()
	check(_hook.get_bend_count() >= 1, "rope blocked by the wall bends")
	for i in range(1, points.size() - 1):
		for junction in concave:
			check(points[i].distance_to(junction) > 4.0, "no bend in the concave corner (bend %s)" % points[i])
		var near_top := points[i].distance_to(Vector2(320, 80)) <= 3.0 or points[i].distance_to(Vector2(336, 80)) <= 3.0
		check(near_top, "bend sits on a convex corner of the wall top (bend %s)" % points[i])
	check(_hook.get_bend_count() == 2, "both wall top corners are used (got %d)" % _hook.get_bend_count())
	_assert_rope_clear("wall rope")
	_finish()


func test_rope_never_passes_through_tiles() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	var path: Array[Vector2] = [Vector2(250, 140), Vector2(250, 240), Vector2(190, 250), Vector2(130, 250),
			Vector2(130, 140), Vector2(192, 130), Vector2(130, 140), Vector2(130, 250), Vector2(190, 250)]
	var pos := Vector2(192, 140)
	for waypoint in path:
		while pos.distance_to(waypoint) > 0.5:
			pos = pos.move_toward(waypoint, 6.0)
			_move_to(pos)
			_assert_rope_clear("frame at %s" % pos)
	_finish()


func test_release_and_death_clear_the_rope() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	_move_to(Vector2(250, 240))
	check(_hook.get_bend_count() == 1, "set up: one bend")
	_hook.cleanup_current_hook()
	check(_hook.get_bend_count() == 0, "release clears the bends")
	check(not _hook.is_hooked(), "release unhooks")
	check(_hook.get_rope_points().is_empty(), "release clears the rope points")

	_anchor = null
	_start(Vector2(192, 140), HOOK_POINT)
	_move_to(Vector2(250, 240))
	check(_hook.get_bend_count() == 1, "set up again: one bend")
	_stub.player_death.emit()
	check(_hook.get_bend_count() == 0, "death clears the bends")
	check(not _hook.is_hooked(), "death unhooks")
	_finish()


func test_wraps_while_running_in_the_physics_loop() -> void:
	await _setup_block()
	_start(Vector2(192, 140), HOOK_POINT)
	_stub.global_position = Vector2(250, 240)
	await physics_frames(3)
	check(_hook.get_bend_count() == 1, "the hook wraps on its own in _physics_process (got %d)" % _hook.get_bend_count())
	_stub.global_position = Vector2(250, 140)
	await physics_frames(3)
	check(_hook.get_bend_count() == 0, "and unwraps on its own (got %d)" % _hook.get_bend_count())
	_finish()


# --- helpers ---------------------------------------------------------------


func _setup_block() -> void:
	await _build_world(func(layer: TileMapLayer, set_solid: Callable) -> void:
		for x in range(10, 14):
			for y in range(10, 14):
				set_solid.call(Vector2i(x, y)))


func _setup_wall_on_floor() -> void:
	await _build_world(func(layer: TileMapLayer, set_solid: Callable) -> void:
		for x in range(0, 31):
			set_solid.call(Vector2i(x, 10))
		for y in range(5, 10):
			set_solid.call(Vector2i(20, y)))


## Builds an empty scene with a Wrappable tile map filled by `fill` and a stub
## player carrying a real GrapplingHook.
func _build_world(fill: Callable) -> void:
	var template: TileMapLayer = load(TILE_MAP_SCENE).instantiate()
	_layer = template
	_layer.clear()
	_layer.add_to_group("Wrappable")
	add_child(_layer)
	var set_solid := func(cell: Vector2i) -> void:
		_layer.set_cell(cell, 1, Vector2i(0, 0))
	fill.call(_layer, set_solid)
	_stub = StubPlayer.new()
	add_child(_stub)
	_hook = load(HOOK_SCENE).instantiate()
	_stub.add_child(_hook)
	# The tile map's bodies exist once the physics server has seen them.
	await physics_frames(3)


## Hooks the rope to a point and puts the player at `player_pos`.
func _start(player_pos: Vector2, hook_pos: Vector2) -> void:
	if is_instance_valid(_anchor):
		_anchor.queue_free()
	_stub.global_position = player_pos
	_anchor = load(ANCHOR_SCENE).instantiate()
	add_child(_anchor)
	_anchor.global_position = hook_pos
	_hook._current_anchor = _anchor
	_hook._on_hit_hookable(hook_pos, _anchor)
	_hook._create_rope()


func _move_to(pos: Vector2) -> void:
	_stub.global_position = pos
	_hook._create_rope()


func _finish() -> void:
	if is_instance_valid(_hook):
		_hook.cleanup_current_hook()
	_stub.queue_free()
	_layer.queue_free()


func _is_deep_in_solid(point: Vector2) -> bool:
	# Inside by more than the 2 px tolerance: all four diagonal neighbours are solid.
	for offset in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
		var cell := _layer.local_to_map(_layer.to_local(point + offset))
		if _layer.get_cell_source_id(cell) == -1:
			return false
	return true


func _assert_rope_clear(label: String) -> void:
	var points: PackedVector2Array = _hook.get_rope_points()
	for i in range(points.size() - 1):
		var length := points[i].distance_to(points[i + 1])
		var steps := maxi(int(length / 2.0), 1)
		for s in steps + 1:
			var point := points[i].lerp(points[i + 1], float(s) / steps)
			if _is_deep_in_solid(point):
				check(false, "%s: rope segment %d passes through a tile at %s" % [label, i, point])
				return
