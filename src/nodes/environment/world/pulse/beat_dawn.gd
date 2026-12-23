class_name BeatDawn
extends Node2D
## dark until its heart beats, then everything under it flares up and stays lit

const FLARE := 4.0
const SETTING := 0.5

## how much of the light stays
@export var stays := 0.6
## s until it is there
@export var rise := 2.0

var _age := INF
var _sets := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	Heartbeat.of(self).beat.connect(_start)
	_set_dark()


func _process(delta: float) -> void:
	if _sets:
		modulate.a = move_toward(modulate.a, 0.0, delta / SETTING)
		if modulate.a == 0.0:
			_set_dark()
		return
	_age += delta
	modulate.a = maxf(exp(-_age * FLARE), stays * smoothstep(0.0, rise, _age))
	set_process(_age < rise)


func reset() -> void:
	_sets = visible
	set_process(visible)


func _set_dark() -> void:
	_sets = false
	visible = false
	set_process(false)


func _start() -> void:
	_sets = false
	_age = 0.0
	visible = true
	set_process(true)
