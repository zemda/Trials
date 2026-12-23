class_name FurtherBack
extends DepthPlane

@onready var _home := (get_parent() as Node2D).global_position


func _follow_view() -> void:
	super()
	global_position += _home * depth_scale
