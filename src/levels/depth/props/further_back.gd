class_name FurtherBack
extends DepthPlane
## the part of a piece that stands behind the play plane, its children lie in px of the piece

@onready var _home := (get_parent() as Node2D).global_position


func _follow_view() -> void:
	super()
	global_position += _home * depth_scale
