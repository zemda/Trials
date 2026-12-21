extends TrialsTest

const HOOK_SCENE := "res://nodes/grappling_hook/GrapplingHook.tscn"
const ANCHOR_SCENE := "res://nodes/grappling_hook/anchor/GrappleAnchor.tscn"
const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"

const BLOCK_TOP_RIGHT := Vector2(224, 160)
const HOOK_POINT := Vector2(170, 100)


class StubPlayer extends CharacterBody2D:
	signal player_death

	func can_grapple() -> bool:
		return false


var _layer: TileMapLayer
var _stub: StubPlayer
var _hook: Node2D
var _anchor: GrappleAnchor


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
		check(_hook.pivot().is_equal_approx(bend), "the pull target is the bend")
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


func _setup_block() -> void:
	await _build_world(func(_grid: TileMapLayer, set_solid: Callable) -> void:
		for x in range(10, 14):
			for y in range(10, 14):
				set_solid.call(Vector2i(x, y)))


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
	await physics_frames(3)


func _start(player_pos: Vector2, hook_pos: Vector2) -> void:
	if is_instance_valid(_anchor):
		_anchor.queue_free()
	_stub.global_position = player_pos
	_anchor = load(ANCHOR_SCENE).instantiate()
	add_child(_anchor)
	_anchor.global_position = hook_pos
	_hook.hang_on(_anchor)
	_hook.update_rope()


func _move_to(pos: Vector2) -> void:
	_stub.global_position = pos
	_hook.update_rope()


func _finish() -> void:
	if is_instance_valid(_hook):
		_hook.cleanup_current_hook()
	_stub.queue_free()
	_layer.queue_free()
