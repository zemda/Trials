class_name HouseShow
extends Node
## The house behind the boards goes by the lamps over the seats, and all who sit in it get up when the call is over.

const LAMPS := 7
const CHANDELIER := 7
const MORNING := 8
const WARMS := 0.55
const DAWNS := 2.4
## how far a lamp jumps past its brightness when it is switched on
const FLASH := 0.45
## lamps per second
const WAVE := 4.5

## with the shader of the hall
@export var pictures: Array[ShaderMaterial]
@export var halo: CanvasItem

var _since := PackedFloat32Array()
var _power := PackedFloat32Array()
var _next := 0
var _level := 1.0
var _wave := -1.0
var _rises := false
var _halo_alpha := 1.0
var _lights: HouseLights


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_since.resize(MORNING + 1)
	_power.resize(MORNING + 1)
	if halo != null:
		_halo_alpha = halo.modulate.a
	reset()
	var level := LevelManager.of(self)
	for lights: HouseLights in level.find_children("*", "HouseLights", true, false):
		_lights = lights
		lights.lit.connect(_light_next)
		lights.up.connect(_light.bind(CHANDELIER))
	for call: CurtainCall in level.find_children("*", "CurtainCall", true, false):
		call.over.connect(_get_up)


func reset() -> void:
	_since.fill(-1.0)
	_next = 0
	_wave = -1.0
	_rises = false
	_level = 1.0
	_paint()


func _process(delta: float) -> void:
	var changes := false
	for i in _since.size():
		if _since[i] >= 0.0 and _since[i] < _warms(i):
			_since[i] += delta
			changes = true
	if _lights != null and _lights.modulate.a != _level:
		_level = _lights.modulate.a
		changes = true
	if _rises and _wave < LAMPS + 2.0:
		_wave += delta * WAVE
		changes = true
	if changes:
		_paint()


func _paint() -> void:
	for i in _since.size():
		var on := clampf(_since[i] / _warms(i), 0.0, 1.0)
		var flash := FLASH * sin(PI * on) if i < MORNING else 0.0
		_power[i] = (smoothstep(0.0, 1.0, on) + flash) * (_level if i < MORNING else 1.0)
	for picture in pictures:
		picture.set_shader_parameter(&"power", _power)
		picture.set_shader_parameter(&"wave", _wave)
	if halo != null:
		halo.modulate.a = _halo_alpha * _power[CHANDELIER]


func _warms(i: int) -> float:
	return DAWNS if i == MORNING else WARMS


func _light_next(_at: Vector2) -> void:
	_light(mini(_next, LAMPS - 1))
	_next += 1


func _light(which: int) -> void:
	if _since[which] < 0.0:
		_since[which] = 0.0


func _get_up() -> void:
	_rises = true
	_light(MORNING)
