extends TrialsTest

const ANCHOR_SCENE := preload("res://nodes/grappling_hook/anchor/GrappleAnchor.tscn")
const TILE_MAP_SCENE := preload("res://levels/level_tile_map.tscn")
const HOOK_POINT_SCENE := preload("res://nodes/environment/world/hook_point/HookPoint.tscn")
const ARENA_ORIGIN := Vector2(-8000, -12000)
const NEAR_HOOK := 24.0
const PIN_TICKS := 60
const PIN_SPREAD := 3.0

var level: Node
var layer: TileMapLayer
var hook: Node2D


## Shoots right after the hook's states have run, where a click would shoot.
class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func use_level(path: String) -> void:
	level = await load_level(path)
	hook = player().get_node("GrapplingHook")


func build_arena() -> void:
	await use_level("res://levels/level01/Level01.tscn")
	layer = TILE_MAP_SCENE.instantiate()
	layer.clear()
	layer.add_to_group("Wrappable")
	level.add_child(layer)
	layer.global_position = ARENA_ORIGIN


func fill(x0: int, y0: int, x1: int, y1: int, solid := true) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			if solid:
				layer.set_cell(Vector2i(x, y), 1, Vector2i(0, 0))
			else:
				layer.erase_cell(Vector2i(x, y))


func add_hook_point(at: Vector2, rotation: float, one_time_chance := -1.0) -> HookPoint:
	var point: HookPoint = HOOK_POINT_SCENE.instantiate()
	point.is_one_time_use = one_time_chance >= 0.0
	point.one_time_use_chance = maxf(one_time_chance, 0.0)
	point.x_scale = 2
	point.rotation = rotation
	level.add_child(point)
	point.global_position = at
	return point


func hook_without_a_shot(at: Vector2) -> void:
	var anchor: Node2D = ANCHOR_SCENE.instantiate()
	get_tree().root.add_child(anchor)
	anchor.global_position = at
	hook._current_anchor = anchor
	hook._on_hit_hookable(at, anchor)


func shoot_at(target: Vector2) -> void:
	hook.fsm.current_state._is_button_held = true
	press("grapple")
	var shooter := Shooter.new()
	shooter.target = target
	hook.add_child(shooter)


func input_action(input: String) -> StringName:
	return &"move_left" if input == "left" else &"move_right"


func reset_player(feet: Vector2, settle_ticks: int, input := "none") -> void:
	release("grapple")
	release("move_left")
	release("move_right")
	release("move_up")
	await physics_frames(3)
	hook.cleanup_current_hook()
	player().teleport(feet)
	player().velocity = Vector2.ZERO
	if input != "none":
		press(input_action(input))
	await physics_frames(settle_ticks)


func rope_length() -> float:
	var points: PackedVector2Array = hook.get_rope_points()
	var total := 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total


func is_touching_terrain() -> bool:
	return player().is_on_ceiling() or player().is_on_wall() or player().is_on_floor()


## -1, or the first tick of PIN_TICKS ticks spent pressed into terrain within PIN_SPREAD px.
func first_pinned_tick(positions: Array[Vector2], pressed_into_terrain: Array[bool]) -> int:
	for start in range(0, positions.size() - PIN_TICKS):
		var pinned := true
		for tick in range(start, start + PIN_TICKS):
			if not pressed_into_terrain[tick] or positions[tick].distance_to(positions[start]) >= PIN_SPREAD:
				pinned = false
				break
		if pinned:
			return start
	return -1
