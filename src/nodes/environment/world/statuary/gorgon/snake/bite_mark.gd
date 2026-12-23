class_name BiteMark
extends Node2D
## The shadow of what comes down there, it fills its rim until it does.

const RIM := Color(0.55, 1.0, 0.82, 0.95)
const FILL := Color(0.55, 1.0, 0.82, 0.45)
const SHADE := Color(0.01, 0.015, 0.02, 0.8)
const WIDE := Vector2(26.0, 5.0)
const EDGE := 24

var _takes := 0.0
var _runs := 0.0
var _rim := PackedVector2Array()

@onready var _dust: CPUParticles2D = $Dust
@onready var _burst: CPUParticles2D = $Burst
@onready var _aims: SoundFuse = $Aims
@onready var _sound: SoundCue = $Sound


func _ready() -> void:
	set_physics_process(false)
	for i in EDGE + 1:
		_rim.append(Vector2.from_angle(TAU * i / EDGE) * WIDE)


## for so many s, 0 takes it away
func show_at(at: Vector2, takes: float) -> void:
	_takes = takes
	_runs = 0.0
	visible = takes > 0.0
	_dust.emitting = takes > 0.0
	set_process(takes > 0.0)
	set_physics_process(takes > 0.0)
	if takes > 0.0:
		global_position = at
		queue_redraw()


func hit() -> void:
	_burst.global_position = global_position
	_burst.restart()
	bang()


func bang() -> void:
	_sound.say_at(global_position, &"strike")


func _physics_process(delta: float) -> void:
	_runs = minf(_runs + delta, _takes)
	_aims.burn(_runs / _takes, _takes)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _takes <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, WIDE)
	draw_circle(Vector2.ZERO, 1.0, SHADE)
	draw_set_transform(Vector2.ZERO, 0.0, WIDE * (_runs / _takes))
	draw_circle(Vector2.ZERO, 1.0, FILL)
	draw_set_transform(Vector2.ZERO)
	draw_polyline(_rim, RIM, 1.5)
