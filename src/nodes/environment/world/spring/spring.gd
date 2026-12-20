class_name Spring
extends Area2D

const PAD_HEIGHT := 12.0
const PLATE := 3.0
const COIL_REST := 6.0
const PLAYER_HALF_EXTENTS := Vector2(7.0, 15.5)
const DEBRIS := preload("res://assets/sprites/world/cracked_block_debris.svg")

## Speed along the launch direction in px/s, about 13 tiles of height at 620
@export var launch_speed: float = 620.0
## Keep the speed that is perpendicular to the launch direction
@export var keep_sideways_speed: bool = true

var _squash := 0.0: set = _set_squash
var _squash_tween: Tween = null

@onready var _coil: Sprite2D = $Coil
@onready var _pad: Sprite2D = $Pad


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false


func _ready() -> void:
	MapKit.dress($Base, MapKit.SPRING_BASE)
	MapKit.dress(_coil, MapKit.SPRING_COIL)
	MapKit.dress(_pad, MapKit.SPRING_PAD)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16.0, PAD_HEIGHT)
	shape.shape = rect
	shape.position = Vector2(0.0, -PAD_HEIGHT / 2.0)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_set_squash(0.0)


func launch_direction() -> Vector2:
	return Vector2.UP.rotated(global_rotation)


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("launch") or body.is_dead:
		return
	var dir := launch_direction()
	var half := absf(dir.x) * PLAYER_HALF_EXTENTS.x + absf(dir.y) * PLAYER_HALF_EXTENTS.y
	var centre: Vector2 = body.global_position + Vector2(0.0, -12.5)
	var target := global_position.dot(dir) + PAD_HEIGHT + half
	body.global_position += dir * (target - centre.dot(dir))
	var velocity: Vector2 = body.velocity
	var along := dir * launch_speed
	body.launch(along + (velocity - dir * velocity.dot(dir)) if keep_sideways_speed else along)
	body.reset_physics_interpolation()
	_play_feedback(dir)


func _play_feedback(dir: Vector2) -> void:
	if _squash_tween != null:
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(self, "_squash", 1.0, 0.04)
	_squash_tween.tween_property(self, "_squash", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.explosiveness = 1.0
	burst.amount = 8
	burst.lifetime = 0.35
	burst.direction = dir
	burst.spread = 40.0
	burst.initial_velocity_min = 60.0
	burst.initial_velocity_max = 140.0
	burst.gravity = Vector2.ZERO
	burst.scale_amount_min = 1.0
	burst.scale_amount_max = 2.0
	burst.texture = DEBRIS
	burst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	burst.add_to_group("debris")
	get_parent().add_child(burst)
	burst.global_position = global_position + dir * PAD_HEIGHT
	get_tree().create_timer(burst.lifetime * 1.5).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free())


func _set_squash(value: float) -> void:
	_squash = value
	if _pad == null:
		return
	var lift := PAD_HEIGHT * (1.0 - 0.4 * value)
	_pad.position.y = -lift
	_coil.scale.y = (lift - 2.0 * PLATE) / COIL_REST
