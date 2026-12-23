class_name WaterPlane
extends DepthPlane

## px behind the play plane, below 0 before it
@export var row := 0.0
## row for the fog, below 0 the same
@export var haze := -1.0
@export var water := 648.0

# px the land has gone by
var gone := 0.0

var _center := Vector2.ZERO


func _follow_view() -> void:
	depth_scale = HousePainter.size_at(row)
	set_instance_shader_parameter(HouseFigure.DEPTH, _in_the_fog())
	super()
	_center = view_center(get_viewport())
	set_instance_shader_parameter(HouseFigure.WATERLINE, _center.y + (water - _center.y) * depth_scale)
	global_position.x -= gone * depth_scale


func _in_the_fog() -> float:
	if haze >= 0.0 and row > 0.0:
		return haze * (1.0 - HouseRows.eye() / row)
	return (row if haze < 0.0 else haze) - HouseRows.eye()


# how often something has come round again, one every period
func _turn(x: float, period: float) -> float:
	return roundf((_center.x + gone - x) / period) * period
