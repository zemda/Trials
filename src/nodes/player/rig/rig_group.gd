class_name RigGroup
extends CanvasGroup
## A figure drawn into one flattened group so a tint or shader hits the whole figure once.


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	visibility_layer = PlayShapes.SHADOWLESS
	fit_margin = 6.0
	clear_margin = 6.0
