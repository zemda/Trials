class_name EclipseDisc
extends Sprite2D
## A sun that another disc slides over, the higher the view is the more of it.

## heights of the view between which it goes on
@export var span := Vector2(0.0, -4000.0)
## where the middle of the other disc is at the first height and at the second, from the middle of the sun
@export var start := Vector2(60.0, 40.0)
@export var end := Vector2(3.0, 2.0)

@onready var _plane := get_viewport() as VistaPlane


func _process(_delta: float) -> void:
	var share := clampf(inverse_lerp(span.x, span.y, _plane.view_center().y), 0.0, 1.0)
	(material as ShaderMaterial).set_shader_parameter(&"shadow", start.lerp(end, share))
