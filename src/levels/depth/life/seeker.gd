class_name Seeker
extends Node2D
## Turns a thing on a sheet, drawn pointing right, to something in the world by clockwork: waits until it has drifted off, runs after it and brakes in time.

@export var target: Node2D
## degrees between which it can turn, 0 is right and -90 up
@export var reach := Vector2(-180.0, 0.0)
## radians per second
@export var top_speed := 0.22
@export var pull := 0.16
## radians the target may drift off before it starts
@export var slack := 0.05

var _speed := 0.0
var _running := false
var _placed := false

@onready var _plane := get_viewport() as VistaPlane


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_placed = false


func _process(delta: float) -> void:
	var off := _goal() - rotation
	if not _placed:
		_placed = true
		_rest()
		rotation += off
	elif _running or absf(off) > slack:
		_running = true
		_speed = move_toward(_speed, signf(off) * minf(top_speed, sqrt(2.0 * pull * absf(off))), 2.0 * pull * delta)
		rotation += _speed * delta
		if absf(off) < 0.004 and absf(_speed) < 0.04:
			_rest()


func _rest() -> void:
	_running = false
	_speed = 0.0


func _goal() -> float:
	var from := deg_to_rad(reach.x)
	var to := deg_to_rad(reach.y)
	var middle := (from + to) * 0.5
	var angle := (_plane.behind(target.global_position) - global_position).angle()
	return clampf(wrapf(angle, middle - PI, middle + PI), from, to)
