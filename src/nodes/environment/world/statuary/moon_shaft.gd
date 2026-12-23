class_name MoonShaft
extends ColorRect
## Moonlight that falls through an opening, a little dust in it. Its place is the middle of the opening.

## px of the opening and down to where it ends
@export var opening := 64.0
@export var fall := 160.0
## px its foot is off its top
@export var slant := 0.0
## px from bar to bar and of a bar, 0 for none
@export var bars := Vector2.ZERO
@export_range(0.0, 1.0, 0.01) var strength := 0.3
## what is left of it at its foot
@export_range(0.0, 1.0, 0.01) var foot := 0.0


func _ready() -> void:
	lay()


func lay() -> void:
	size = Vector2(opening + absf(slant), fall)
	position.x = opening * -0.5 + minf(slant, 0.0)
	for key: StringName in [&"size", &"slant", &"bars", &"strength", &"foot"]:
		set_instance_shader_parameter(key, get(key))
