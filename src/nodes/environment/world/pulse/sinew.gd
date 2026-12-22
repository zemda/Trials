class_name Sinew
extends Sprite2D

const BACK_TIME := 0.18
const STUMP := 0.22

## where it comes out of the ground
@export var root := Vector2.ZERO

var _root: Vector2
var _hold: Vector2
var _tween: Tween
var _torn := false

@onready var _carrier: Node2D = get_parent().get_parent()


func _ready() -> void:
	top_level = true
	_hold = position
	_root = _carrier.global_transform * root
	stretch()


func stretch() -> void:
	if not _torn:
		_span(_carrier.global_transform * _hold)


func snap() -> void:
	if _torn:
		return
	_torn = true
	var end := _carrier.global_transform * _hold
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_span, end, _root.lerp(end, STUMP), BACK_TIME)


func heal() -> void:
	if _tween != null:
		_tween.kill()
	_torn = false
	stretch()


func _span(end: Vector2) -> void:
	var way := end - _root
	global_position = _root
	global_rotation = way.angle() - PI / 2.0
	scale.y = way.length() / texture.get_height()
