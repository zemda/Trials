class_name CheckpointFlag
extends ColorRect

enum Look { INACTIVE, ACTIVE, COMPLETED }

const FADE_TIME := 0.5
const POLE_X_UV := 0.15
const POLE_TOP_UV := 0.25
const MOTION_PARAMS: Array[StringName] = [&"wave_speed", &"wave_amplitude", &"pulse_min", &"pulse_max"]
## how each look scales wave_speed, wave_amplitude, pulse_min and pulse_max of the material
const MOTION := {
	Look.INACTIVE: [1.0, 1.0, 1.0, 1.0],
	Look.ACTIVE: [1.5, 1.2, 1.1, 1.1],
	Look.COMPLETED: [0.7, 0.5, 0.9, 0.8],
}

@export var inactive_color: Color = Color(1.0, 0.0, 0.0, 1.0)
@export var active_color: Color = Color(0.0, 1.0, 0.0, 1.0)
@export var completed_color: Color = Color(0.5, 0.5, 0.5, 1.0)

var _shader: ShaderMaterial
var _calm_motion: Array[float] = []
var _glow := 1.0
var _tween: Tween
var _kit_art: CheckpointKitArt

@onready var _sparks: Array[CPUParticles2D] = [$SparkTop, $SparkMiddle, $SparkBottom]


func _ready() -> void:
	material = material.duplicate()
	_shader = material as ShaderMaterial
	_glow = _shader.get_shader_parameter(&"glow_intensity")
	for param in MOTION_PARAMS:
		_calm_motion.append(_shader.get_shader_parameter(param))
	_set_motion(Look.INACTIVE)
	_wear_kit()
	_set_color(inactive_color)


## where the pole meets the ground, from the checkpoint's origin
func pole_base() -> Vector2:
	var corner := Vector2(offset_left, offset_top)
	var rect := Vector2(offset_right, offset_bottom) - corner
	var pole_height: float = (material as ShaderMaterial).get_shader_parameter(&"pole_height")
	return corner + Vector2(POLE_X_UV, POLE_TOP_UV + pole_height) * rect


func light() -> void:
	_fade(Look.ACTIVE, inactive_color, active_color, _glow * 3.0, _glow, Tween.TRANS_ELASTIC)
	_set_sparks(true)


func dim() -> void:
	_fade(Look.COMPLETED, active_color, completed_color, _glow, _glow * 0.7, Tween.TRANS_LINEAR)
	_tween.tween_callback(_set_sparks.bind(false))


func _fade(look: Look, from: Color, to: Color, glow_from: float, glow_to: float, trans: Tween.TransitionType) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_set_motion(look)
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(trans)
	_tween.tween_method(_set_color, from, to, FADE_TIME)
	_tween.parallel().tween_method(_set_glow, glow_from, glow_to, FADE_TIME)


func _wear_kit() -> void:
	var kit := MapKit.of(self)
	if kit == null or not kit.has(MapKit.CHECKPOINT) or not kit.has(MapKit.CHECKPOINT_GLOW):
		return
	material = null
	_kit_art = CheckpointKitArt.new(kit, -Vector2(offset_left, offset_top))
	add_child(_kit_art)
	for spark in _sparks:
		spark.position = _kit_art.position + CheckpointKitArt.FLAME


func _set_motion(look: Look) -> void:
	for i in MOTION_PARAMS.size():
		_shader.set_shader_parameter(MOTION_PARAMS[i], _calm_motion[i] * MOTION[look][i])


func _set_glow(glow: float) -> void:
	_shader.set_shader_parameter(&"glow_intensity", glow)


func _set_color(color: Color) -> void:
	_shader.set_shader_parameter(&"glow_color", color)
	for spark in _sparks:
		spark.color = color
	if _kit_art != null:
		_kit_art.set_glow(color)


func _set_sparks(on: bool) -> void:
	for spark in _sparks:
		spark.emitting = on
