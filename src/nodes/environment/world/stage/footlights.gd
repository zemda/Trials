class_name Footlights
extends Node2D
## The row of lamps at the front of the stage. They flicker by themselves and flare up at a blow.

## where they stand, on the edge of the floor
@export var lamps := PackedVector2Array()
@export var hood: Texture2D
## what takes their light, a flare is passed on to it
@export var shines_on: Array[ShaderMaterial] = []
@export var reach := Vector2(150.0, 118.0)
## how fast a flare dies down (1/s)
@export var calms := 5.0

var _flare := 0.0

@onready var _glow: Sprite2D = $Glow


func _ready() -> void:
	_glow.draw.connect(_draw_glow)
	set_process(false)


func flare(strength: float) -> void:
	_flare = maxf(_flare, strength)
	set_process(true)


func _process(delta: float) -> void:
	_flare = move_toward(_flare * exp(-calms * delta), 0.0, 0.05 * delta)
	for each in shines_on:
		each.set_shader_parameter(&"flare", _flare)
	set_process(_flare > 0.0)


func _draw() -> void:
	var size := hood.get_size() * 0.5
	for lamp in lamps:
		draw_texture_rect(hood, Rect2(lamp - Vector2(size.x * 0.5, 0.0), size), false)


func _draw_glow() -> void:
	for i in lamps.size():
		_glow.draw_texture_rect(_glow.texture, Rect2(lamps[i] - reach * Vector2(0.5, 0.72), reach), false, Color(fposmod(i * 0.37, 1.0), 0.0, 0.0))
