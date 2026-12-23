class_name StoneTrail
extends Sprite2D
## What a stone figure leaves on the floor from where it knelt to where it is now.

## px of it under the figure
const UNDER := 10.0

@onready var _figure: StoneFigure = get_parent()
@onready var _from := global_position
@onready var _gaze := PlayerGaze.of(self)


func _ready() -> void:
	top_level = true
	region_rect.size.x = 0.0


func _process(_delta: float) -> void:
	set_instance_shader_parameter(StoneFigure.EYES, _gaze.eyes())
	var way := _figure.global_position.x - _from.x
	var long := floorf(absf(way) + UNDER) if absf(way) > 1.0 else 0.0
	if long == region_rect.size.x:
		return
	region_rect.size.x = long
	global_position = _from + Vector2(minf(floorf(way), 0.0) - (UNDER if way < 0.0 else 0.0), 0.0)
