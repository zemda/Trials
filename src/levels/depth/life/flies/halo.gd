class_name Halo
extends Sprite2D
## The glow of something that hangs on another plane: it lies on this one and moves with that one.

## `near_scale` of the plane the light hangs on
@export var hangs_at := 0.5

var _home := Vector2.ZERO
var _start := Vector2.ZERO

@onready var _plane := get_viewport() as VistaPlane


func _ready() -> void:
	_home = (_plane.get_parent() as Vista).home
	_start = position


func _process(_delta: float) -> void:
	position = _start + _home * _plane.near_scale + (_home - _plane.view_center()) * (hangs_at - _plane.near_scale)
