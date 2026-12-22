class_name TideReplayTrack
extends ReplayTrack
## of the water in a recording only the line of its surface is shown

const LINE := 1.0

@export var water: ColorRect


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var copy := GhostVisualCopy.Result.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	copy.base_scale_x = 0.0
	var surface := ColorRect.new()
	surface.position.x = water.position.x
	surface.size = Vector2(water.size.x, LINE)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	copy.root.add_child(surface)
	return copy
