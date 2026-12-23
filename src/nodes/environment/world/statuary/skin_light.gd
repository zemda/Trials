class_name SkinLight
extends Node2D
## Whatever has her skin in this hall is lit by his look and by hers.

const EYES := &"eyes"
const SIDE := &"side"
const HER := &"her"
const LIDS := &"lids"
const CLOCK := &"clock"
const TURNS := 9.0
const FLARES := 12.0
## px her eye is in front of the wall
const NEAR := 100.0

@export var mask: Mask
@export var skins: Array[ShaderMaterial]

var _gaze: PlayerGaze
var _clock := 0.0
var _side := 1.0
var _glow := 0.0


func _ready() -> void:
	_gaze = PlayerGaze.of(self)


func _process(delta: float) -> void:
	_clock += delta
	_side = move_toward(_side, float(_gaze.side), delta * TURNS)
	_glow = move_toward(_glow, mask.look.modulate.a, delta * FLARES)
	var eye := mask.look.eyes()
	for skin in skins:
		skin.set_shader_parameter(EYES, _gaze.eyes())
		skin.set_shader_parameter(SIDE, _side)
		skin.set_shader_parameter(HER, Vector3(eye.x, eye.y, NEAR))
		skin.set_shader_parameter(LIDS, _glow)
		skin.set_shader_parameter(CLOCK, _clock)
