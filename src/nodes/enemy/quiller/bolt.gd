class_name Bolt
extends Projectile

const PEG_LENGTH := 16.0
const TRAIL_WIDTH := 2.0

## seconds a bolt stuck in a wall can be stood on
@export_range(0.5, 10.0) var stick_time: float = 3.0
## the last seconds of it, the bolt flickers before it is gone
@export_range(0.0, 2.0) var crumble_time: float = 0.5

var _stuck_ticks_left := -1
## until then it lies on the bow, and the quiller shows it
var _is_off := false

@onready var _head: Sprite2D = $Sprite2D
@onready var _tip: Sprite2D = $Sprite2D/Tip
@onready var _peg: StaticBody2D = $Peg
@onready var _body_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	super._ready()
	_trail.width = TRAIL_WIDTH
	_pass_through_targets(true)
	_head.visible = false


func is_stuck() -> bool:
	return _stuck_ticks_left >= 0


func _dress_head(head: Sprite2D) -> void:
	head.self_modulate = MapKit.edge_of(self)


func _physics_process(delta: float) -> void:
	if is_stuck():
		_age_peg()
		return
	if not _is_off and global_position.distance_to(shooter_position) >= Quiller.TIP:
		_leave_bow()
	rotation = velocity.angle()
	super._physics_process(delta)


func _leave_bow() -> void:
	_is_off = true
	_head.visible = true


func _extend_trail(delta: float) -> void:
	if _is_off:
		super._extend_trail(delta)


func _switch_sides() -> void:
	super._switch_sides()
	_pass_through_targets(false)
	_go_out()


## it can no longer kill him
func _go_out() -> void:
	_tip.visible = false
	color = MapKit.edge_of(self)
	_trail.gradient.set_color(0, Color(color, 0.0))
	_trail.gradient.set_color(1, Color(color, 0.9))


## switch targets only answer to a bolt a ward has turned back
func _pass_through_targets(on: bool) -> void:
	for node in get_tree().get_nodes_in_group(SwitchTarget.GROUP):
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
	_leave_bow()
	_go_out()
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
