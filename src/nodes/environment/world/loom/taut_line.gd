class_name TautLine
extends Node2D
## A slack line nobody minds until it goes tight and rings.

const POINTS := 25
## seconds until it lies still again
const RINGS := 1.6
const PITCH := 11.0

## its other end, from here
@export var to := Vector2(0, -400)
## px it hangs through
@export var slack := 46.0
@export var pull_time := 0.16
@export var dim := Color(0.3, 0.28, 0.32)
@export var bright := Color(0.72, 0.47, 0.86)

var _show: Tween

@onready var _line: Line2D = $Line
@onready var _sound: AudioStreamPlayer2D = $Sound


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_sound.position = to * 0.5
	reset()


func reset() -> void:
	if _show != null:
		_show.kill()
	_lay(slack, dim)


func pull() -> void:
	_sound.play()
	_show = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_show.tween_method(func(left: float) -> void: _lay(slack * left, dim.lerp(bright, 1.0 - left)), 1.0, 0.0, pull_time)
	_show.tween_method(func(at: float) -> void: _lay(5.0 * exp(-3.0 * at) * sin(TAU * PITCH * at), bright), 0.0, RINGS, RINGS)


func _lay(depth: float, colour: Color) -> void:
	var points := PackedVector2Array()
	var aside := to.normalized().orthogonal()
	for i in POINTS:
		var at := i / float(POINTS - 1)
		points.append(to * at + aside * depth * 4.0 * at * (1.0 - at))
	_line.points = points
	_line.default_color = colour
