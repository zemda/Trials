class_name TrapTest
extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const ORIGIN := Vector2(0.0, -6000.0)
const FEET := Vector2(0.0, 15.0)

var level: Node
var deaths: int = 0
var held: Variant = null
var _nodes: Array[Node] = []
var _counter: Callable


func arena_begin() -> void:
	level = await load_level(LEVEL)
	deaths = 0
	held = null
	_counter = func() -> void: deaths += 1
	player().player_death.connect(_counter)
	player().get_node("HazardDetector").monitoring = true
	player().is_dead = false
	player().global_position = ORIGIN + Vector2(0.0, -2000.0)
	player().velocity = Vector2.ZERO
	await physics_frames(2)


func arena_end() -> void:
	held = null
	if player().player_death.is_connected(_counter):
		player().player_death.disconnect(_counter)
	player().is_dead = false
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	await physics_frames(2)


func box(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = rect.size
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = ORIGIN + rect.position + rect.size * 0.5
	_nodes.append(body)
	return body


func add_trap(scene: PackedScene, at: Vector2, props: Dictionary = {}, rotation_degrees := 0.0) -> Node2D:
	var trap: Node2D = scene.instantiate()
	for key: String in props:
		trap.set(key, props[key])
	level.add_child(trap)
	trap.global_position = ORIGIN + at
	trap.rotation_degrees = rotation_degrees
	trap.reset_physics_interpolation()
	_nodes.append(trap)
	return trap


func hold_at(feet: Vector2) -> void:
	held = ORIGIN + feet - FEET
	_apply_hold()


func release_hold() -> void:
	held = null


func _apply_hold() -> void:
	if held != null and not player().is_dead:
		player().global_position = held
		player().velocity = Vector2.ZERO


func step(frames: int) -> void:
	for i in frames:
		_apply_hold()
		await get_tree().physics_frame


func step_until(condition: Callable, max_frames: int) -> int:
	for i in max_frames:
		if condition.call():
			return i
		await step(1)
	return -1


func place_player(feet: Vector2) -> void:
	player().global_position = ORIGIN + feet - FEET
	player().velocity = Vector2.ZERO
	await physics_frames(1)


func wait_for_respawn() -> void:
	await physics_frames(90)
