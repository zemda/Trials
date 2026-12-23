class_name Onlookers
extends Node2D
## Behind his back somebody steps to every window and looks down at him. When he turns they are gone.

## s a lamp needs to come up
const COMES := 0.5
## angles of the shutter: thrown open, as it hangs, shut
const OPEN := 0.2
const HANGS := 1.0
const SHUT := 2.7

@export var windows: Array[Sprite2D] = []
## s between two of them
@export var every := 0.35
## of the last window, hinged at its left edge
@export var shutter: Sprite2D
## times it swings per s, and s until it hangs
@export var swings := 0.9
@export var settles := 2.2

var _since := 0.0
var _angle := SHUT
var _gone := INF
var _said := false

@onready var _gaze := PlayerGaze.of(self)
@onready var _sound := SoundCue.under(shutter, 900.0)


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	reset()


func _physics_process(delta: float) -> void:
	if _gaze.sees(global_position):
		if _since > _last():
			_gone = 0.0
		_since = 0.0
		_gone += delta
	else:
		_since += delta
		if _since > _last():
			_throw_open(delta)


func _process(_delta: float) -> void:
	var eyes := _gaze.eyes()
	for i in windows.size():
		var there := clampf((_since - i * every) / COMES, 0.0, 1.0)
		windows[i].set_instance_shader_parameter(GiantHand.LOOK, there)
		windows[i].set_instance_shader_parameter(GiantHand.EYES, eyes)
	var angle := _angle
	if _gone < INF and _since == 0.0:
		angle = HANGS + (OPEN - HANGS) * exp(-_gone / settles) * cos(_gone * swings * TAU)
		_angle = angle
	shutter.scale.x = cos(angle)


func reset() -> void:
	_since = 0.0
	_gone = INF
	_angle = SHUT
	_said = false


func _throw_open(delta: float) -> void:
	_angle = move_toward(_angle, OPEN, delta * 9.0)
	if not _said:
		_said = true
		_sound.say(&"hinge")


func _last() -> float:
	return (windows.size() - 1) * every
