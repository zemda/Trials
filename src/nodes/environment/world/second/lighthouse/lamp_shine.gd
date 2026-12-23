class_name LampShine
extends PointLight2D

@export var lamp: LastLamp
## with the lamp at its full power
@export var full := 2.0

@onready var _clockwork: AudioStreamPlayer2D = $Clockwork


func _process(_delta: float) -> void:
	energy = full * lamp.power
	enabled = lamp.is_lit
	if _clockwork.playing != lamp.is_lit:
		_clockwork.playing = lamp.is_lit
