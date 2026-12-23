class_name WeaverLamp
extends Node2D
## A lantern on a ledge. It goes on when his next flight has to end there.

## seconds until it burns, and is out
@export var fades := 0.25
@export var glow := Color(1.0, 0.74, 0.44, 0.85)
@export var glow_reaches := 84.0
## times a second it flickers, and how much
@export var flickers := Vector2(1.7, 0.07)

var is_lit := false

var _time := 0.0

@onready var _burning: Node2D = $Burning
@onready var _flame: Sprite2D = $Burning/Flame
@onready var _halo: Sprite2D = $Burning/Halo
@onready var _cue: SoundCue = $Cue


func _ready() -> void:
	_halo.texture = LightDisc.texture()
	_halo.scale = Vector2.ONE * LightDisc.scale_for(glow_reaches)
	_halo.modulate = glow
	put_out()


func light(on: bool) -> void:
	if on == is_lit:
		return
	is_lit = on
	_burning.show()
	set_process(true)
	if on:
		_cue.say(&"lantern_lit", 0.6)


## at once
func put_out() -> void:
	is_lit = false
	_burning.modulate.a = 0.0
	_burning.hide()
	set_process(false)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 1.0 / flickers.x)
	_burning.modulate.a = move_toward(_burning.modulate.a, float(is_lit), delta / fades)
	_flame.scale.y = 1.0 + sin(TAU * flickers.x * _time) * flickers.y
	if _burning.modulate.a == 0.0:
		put_out()
