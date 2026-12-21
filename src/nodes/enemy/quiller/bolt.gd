class_name Bolt
extends Projectile

const KIT_KEY: StringName = &"bolt"
const PEG_LENGTH := 16.0

## seconds a bolt stuck in a wall can be stood on
@export_range(0.5, 10.0) var stick_time: float = 3.0
## the last seconds of it, the bolt flickers before it is gone
@export_range(0.0, 2.0) var crumble_time: float = 0.5

var _stuck_ticks_left := -1

@onready var _peg: StaticBody2D = $Peg
@onready var _body_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	super._ready()
	_pass_through_targets(true)


func is_stuck() -> bool:
	return _stuck_ticks_left >= 0


func _dress_head(head: Sprite2D) -> void:
	head.texture = MapKit.texture_for(self, KIT_KEY, head.texture)


func _physics_process(delta: float) -> void:
	if is_stuck():
		_age_peg()
		return
	rotation = velocity.angle()
	super._physics_process(delta)


func _switch_sides() -> void:
	super._switch_sides()
	_pass_through_targets(false)


## switch targets only answer to a bolt a ward has turned back
func _pass_through_targets(on: bool) -> void:
	for node in get_tree().get_nodes_in_group("switch_targets"):
		var target := node as PhysicsBody2D
		if target == null:
			continue
		if on:
			add_collision_exception_with(target)
		else:
			remove_collision_exception_with(target)


func _hit(collider: Node, normal: Vector2) -> void:
	if collider is TileMapLayer and absf(normal.x) > 0.5:
		_stick(normal)
	else:
		super._hit(collider, normal)


func _stick(normal: Vector2) -> void:
	_stuck_ticks_left = maxi(1, roundi(stick_time * Engine.physics_ticks_per_second))
	velocity = Vector2.ZERO
	collision_layer = 0
	_body_shape.set_deferred("disabled", true)
	_trail.visible = false
	rotation = Vector2(-signf(normal.x), 0.0).angle()
	_peg.global_position = global_position + Vector2(normal.x * PEG_LENGTH * 0.5, 0.0)
	_peg.get_node("CollisionShape2D").set_deferred("disabled", false)
	reset_physics_interpolation()


func _age_peg() -> void:
	_stuck_ticks_left -= 1
	var crumbling := _stuck_ticks_left < roundi(crumble_time * Engine.physics_ticks_per_second)
	modulate.a = 0.35 if crumbling and (_stuck_ticks_left / 3) % 2 == 0 else 1.0
	if _stuck_ticks_left == 0:
		queue_free()
