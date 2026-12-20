class_name VentColumn
extends ForceSource

## upward acceleration in px/s2 while the column blows
@export var lift: float = 3500.0

var blowing: bool = false
## column size in px, centred on the node
var size: Vector2 = Vector2.ZERO


func force_at(point: Vector2, _frame: int) -> Vector2:
	if not blowing or not Rect2(global_position - size * 0.5, size).has_point(point):
		return Vector2.ZERO
	return Vector2(0.0, -lift)
