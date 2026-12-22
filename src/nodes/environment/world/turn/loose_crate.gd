class_name LooseCrate
extends CharacterBody2D
## Falls on its line to the other side when the hall turns, a white outline shows where it will lie.

const GRAVITY := 980.0
const MAX_FALL := 600.0
const REACH := 1000.0
const WORLD := 1
## it stops a hair above a player so he can walk out
const PLAYER_GAP := 1.0

## its picture is never shown upside down
@export var lands_upright := false

@onready var _shape: CollisionShape2D = $Shape
@onready var _sprite: Sprite2D = $Sprite
@onready var _mark: Sprite2D = $Mark


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	var fall := Vector2.DOWN * velocity.y * delta
	var ahead := move_and_collide(fall + Vector2.DOWN * PLAYER_GAP, true)
	if ahead != null and ahead.get_collider() is Player:
		velocity.y = 0.0
	elif move_and_collide(fall) != null:
		velocity.y = 0.0
		set_physics_process(false)
		_mark_landing()


func _on_crossed(map: Transform2D) -> void:
	velocity = map.basis_xform(velocity)
	if not lands_upright:
		_sprite.flip_v = not _sprite.flip_v
	_mark.hide()
	set_physics_process(true)


func _mark_landing() -> void:
	var cast := PhysicsShapeQueryParameters2D.new()
	cast.shape = _shape.shape
	cast.transform = global_transform
	cast.motion = Vector2.UP * REACH
	cast.collision_mask = WORLD
	cast.exclude = [get_rid()]
	_mark.position = cast.motion * get_world_2d().direct_space_state.cast_motion(cast)[0]
	_mark.show()
