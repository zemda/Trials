class_name BeatDawn
extends Node2D
## dark until its heart beats, then everything under it flares up and stays lit

const FLARE := 4.0

## how much of the light stays
@export var stays := 0.6
## s until it is there
@export var rise := 2.0

var _age := INF


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	Heartbeat.of(self).beat.connect(_start)
	reset()


func _process(delta: float) -> void:
	_age += delta
	modulate.a = maxf(exp(-_age * FLARE), stays * smoothstep(0.0, rise, _age))
	set_process(_age < rise)


func reset() -> void:
	visible = false
	set_process(false)


func _start() -> void:
	_age = 0.0
	visible = true
	set_process(true)
