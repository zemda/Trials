class_name LightInBreath
extends Sprite2D
## so light that every breath takes it along, in still air it sinks. Frames: level, tilted left, tilted right

const CARRIED := 190.0
const SINKS := 52.0
const SLUGGISH := 2.4
const SWAY := 6.0
const SWAY_SPEED := 2.9
const TILTS := 0.45

@export var breath: BreathZone
## px it can rise
@export var height := 400.0

var _up := 0.0
var _speed := 0.0
var _age := 0.0

@onready var _lies := position


func _ready() -> void:
	breath.turned.connect(set_physics_process.bind(true).unbind(1))
	add_to_group(LevelManager.RESETS)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_age += delta
	var blows := breath.signed_envelope(Engine.get_physics_frames())
	_speed = lerpf(_speed, blows * CARRIED if blows != 0.0 else -SINKS, 1.0 - exp(-SLUGGISH * delta))
	_up = clampf(_up + _speed * delta, 0.0, height)
	var sway := sin(_age * SWAY_SPEED) * minf(_up / SWAY, 1.0)
	position = _lies + Vector2(sway * SWAY, -_up)
	frame = 0 if absf(sway) < TILTS else (1 if sway < 0.0 else 2)
	if _up == 0.0 and _speed < 0.0:
		_speed = 0.0
		set_physics_process(false)


func reset() -> void:
	_up = 0.0
	_speed = 0.0
	_age = 0.0
	position = _lies
	frame = 0
	set_physics_process(false)
	reset_physics_interpolation()
