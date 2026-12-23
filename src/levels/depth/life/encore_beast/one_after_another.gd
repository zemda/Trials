class_name OneAfterAnother
extends Node2D
## What hangs in a row moves in a row: a slow breath goes through it from end to end, and every beat runs along it as a jolt.

const FADES := 4.2
const SHAKES := 17.0
const QUIET := 4.0

## px each rises and sinks, rad each turns
@export var lift := 2.6
@export var turn := 0.014
## s one breath takes
@export var breath := 6.4
## rad the next one is behind
@export var apart := 0.36
@export var jolt := 7.0
@export var jolt_turn := 0.042
## how many the jolt passes in a second
@export var pace := 38.0

var _rest: PackedVector2Array

@onready var _row := get_children()
@onready var _heart := Heartbeat.of(self)


func _ready() -> void:
	for each: Node2D in _row:
		_rest.append(each.position)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0 / breath * TAU
	var age := minf(_heart.age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second, QUIET)
	for i in _row.size():
		var phase := now - i * apart
		var since := maxf(age - i / pace, 0.0)
		var kick := exp(-since * FADES) * sin(since * SHAKES)
		var each: Node2D = _row[i]
		each.position = _rest[i] + Vector2(kick * jolt * 0.3, lift * sin(phase) - kick * jolt)
		each.rotation = turn * cos(phase) + jolt_turn * kick
