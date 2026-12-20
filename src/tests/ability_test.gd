class_name AbilityTest
extends TrialsTest

const ORIGIN := Vector2(0.0, -7000.0)
const DEMO := "res://tests/fixtures/ability_demo.tscn"
var DASH := AbilityCatalog.flag(PlayerAbilities.DASH)
var GLIDE := AbilityCatalog.flag(PlayerAbilities.GLIDE)
var SLAM := AbilityCatalog.flag(PlayerAbilities.SLAM)

var level: Node
var _solids: Array[Node] = []


func arena(flags: int) -> void:
	level = await load_level("res://levels/level01/Level01.tscn")
	solid(ORIGIN + Vector2(0.0, 16.0), Vector2(2000.0, 32.0))
	player().abilities.set_all(flags)
	await place(ORIGIN)


func solid(centre: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = centre
	_solids.append(body)
	return body


func add(node: Node2D, at: Vector2) -> Node2D:
	level.add_child(node)
	node.global_position = at
	_solids.append(node)
	return node


func place(at: Vector2, settle := 10) -> void:
	player().global_position = at
	player().velocity = Vector2.ZERO
	player().fsm.change_state_to_default()
	player().update_sprite_flip(1.0)
	player().reset_physics_interpolation()
	await physics_frames(settle)


func tap(action: StringName) -> void:
	await between_ticks()
	press(action)
	await get_tree().physics_frame
	release(action)


func state() -> StringName:
	return player().fsm.current_state.state_name


# -1 when it never holds
func ticks_until(done: Callable, limit: int) -> int:
	for tick in limit:
		await get_tree().physics_frame
		if done.call():
			return tick + 1
	return -1


func jump_to_apex() -> void:
	await between_ticks()
	press("move_up")
	await ticks_until(func() -> bool: return player().velocity.y < 0.0, 10)
	await ticks_until(func() -> bool: return player().velocity.y >= 0.0, 120)
	release("move_up")


func clear() -> void:
	await release_inputs()
	for node in _solids:
		if is_instance_valid(node):
			node.queue_free()
	_solids.clear()
	await physics_frames(2)
