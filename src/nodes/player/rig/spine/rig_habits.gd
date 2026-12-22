class_name RigHabits
extends RefCounted
## what a body does on its own while it stands, counted from the moment it came to rest

const FLINCH := 0.1

enum { SHIFTS, BLINKS, GLANCES }

## lift of the breath (px)
var chest := 0.0
var head := 0.0
## how far the hips are off the middle (px)
var weight := 0.0
var eyes_shut := false
## -1 looks back, 1 further ahead
var glance := 0.0
var calm := 0.0

var _settings: HabitSettings
var _rested := 0.0
var _breath := 0.0
var _tired := 0.0
## another one every time he stops
var _seed := 0
## how each habit turned out this time round
var _round := PackedInt32Array([-1, -1, -1])
var _luck := PackedFloat32Array([0.0, 0.0, 0.0])


func _init(settings: HabitSettings) -> void:
	_settings = settings


func step(still: bool, effort: float, tick: int, delta: float) -> void:
	if effort != _tired:
		_tired = move_toward(_tired, effort, delta / (_settings.tired_after if effort > _tired else _settings.tired_until))
	if still:
		if _rested == 0.0:
			_round.fill(-1)
		_rested += delta
		_breath += delta / _settings.breath_time * (1.0 + _settings.tired_faster * _tired)
		calm = move_toward(calm, 1.0, delta / _settings.calm_down)
	else:
		_seed = tick
		if calm == 0.0 and _rested == 0.0:
			return
		_rested = 0.0
		_breath = 0.0
		calm = move_toward(calm, 0.0, delta / FLINCH)
	var deep := _settings.breath_lift * RigPose.CELL * (1.0 + _settings.tired_deeper * _tired) * calm
	chest = deep * _lift(_breath)
	head = deep * _lift(_breath - _settings.breath_head_late)
	_shift_weight(_rested / _settings.weight_time)
	_blink(_rested / _settings.blink_time)
	_look_round(_rested / _settings.glance_time)


func _shift_weight(time: float) -> void:
	var side := _chance(time, SHIFTS)
	var at := fposmod(time, 1.0)
	var over := smoothstep(0.17, 0.24, at) - smoothstep(0.74, 0.81, at)
	var way := 0.0 if side < 0.3 and time > 1.0 else signf(side - 0.65)
	weight = way * over * _settings.weight_shift * RigPose.CELL * calm


func _blink(time: float) -> void:
	var at := fposmod(time, 1.0) - 0.15 - 0.6 * _chance(time, BLINKS)
	eyes_shut = _rested > 0.0 and at >= 0.0 and at < _settings.blink / _settings.blink_time


func _look_round(time: float) -> void:
	var turn := _chance(time, GLANCES)
	var at := fposmod(time, 1.0) - 0.4 - 0.25 * turn
	var looks := at >= 0.0 and at < _settings.glance / _settings.glance_time and turn > 0.25
	glance = (-1.0 if turn < 0.7 else 1.0) * calm if looks else 0.0


## in fast, out slow, and a short rest before the next one
static func _lift(breath: float) -> float:
	var at := fposmod(breath, 1.0) if breath > 0.0 else 0.0
	return smoothstep(0.0, 0.26, at) - smoothstep(0.36, 0.84, at)


func _chance(time: float, habit: int) -> float:
	var now := floori(time)
	if _round[habit] != now:
		_round[habit] = now
		var mixed := (_seed * 73856093) ^ (now * 19349663) ^ ((habit + 1) * 83492791)
		mixed = (mixed ^ (mixed >> 13)) * 1274126177 & 0x7fffffff
		_luck[habit] = float(mixed >> 8 & 0xffff) / 65536.0
	return _luck[habit]
