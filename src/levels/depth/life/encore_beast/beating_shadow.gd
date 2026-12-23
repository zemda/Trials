class_name BeatingShadow
extends Node2D
## Something outside waits drawn back and strikes the skin at every beat, one sees its shadow turn about the hand that holds it.

const STRIKE := 0.05
const BOUNCE := 0.16
const BACK := 1.9
const SWAY := 5.3

## rad between where it waits and where it strikes
@export var swing := -0.42
## how much bigger the shadow is while it is off the skin
@export var off_skin := 0.14

@onready var _struck := rotation
@onready var _heart := Heartbeat.of(self)


func _process(_delta: float) -> void:
	var age := minf(_heart.age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second, BACK)
	var away := 1.0 - smoothstep(0.0, STRIKE, age)
	away += 0.3 * smoothstep(STRIKE, BOUNCE, age) + 0.7 * smoothstep(BOUNCE, BACK, age)
	var sway := 0.03 * sin(Time.get_ticks_msec() / 1000.0 / SWAY * TAU)
	rotation = _struck + away * (swing + sway)
	scale = Vector2.ONE * (1.0 + away * off_skin)
