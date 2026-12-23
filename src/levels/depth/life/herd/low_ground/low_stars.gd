class_name LowStars
extends WaterProp
# they go out in the smoke

## x of the view, there they begin to and there they are gone
@export var goes := Vector2(940.0, 1300.0)


func _follow_view() -> void:
	super()
	modulate.a = 1.0 - smoothstep(goes.x, goes.y, _center.x)
	visible = modulate.a > 0.0
