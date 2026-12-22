class_name Wanderer
extends Node2D
## runs on a plain of his own, the node itself waits where he will stop

signal arrived

const SPEED := 220.0
const PUSH := 1200.0
const BRAKE := 1300.0
const RUN_IN := 64.0
const ABOVE_GROUND := 3.0
const GRAVITY := 980.0
## a short hop, and how far before the stop it starts
const HOP := 185.0
const HOP_RUN := 44.0

## under his feet where he stops on a stump
@export var step: CollisionShape2D

## of the plain, in the world shown
var origin := Vector2.ZERO:
	set(value):
		origin = value
		_figure.position = value
var is_there := true

var _way := 0.0
var _goal := 0.0
var _x := 0.0
var _last_x := 0.0
var _speed := 0.0
## half the width and the height of what he stops on
var _stump := Vector2.ZERO
var _height := 0.0
var _rise := 0.0
var _in_air := false
var _waits := false

@onready var heart: HeartLight = $HeartLight
@onready var _figure: TintedRig = $Figure


func _ready() -> void:
	_figure.visible = true
	_figure.rig.reset_pose(Vector2(0.0, -ABOVE_GROUND), 1.0)


func run(way: float) -> void:
	_way = way
	is_there = false


## returns how far the view has to jump with him
func arrive(at: Vector2, stump := Vector2.ZERO) -> Vector2:
	if _way != 0.0:
		_goal = _x + _way * RUN_IN
		_way = 0.0
	var by := at - Vector2(_goal, 0.0) - origin
	origin += by
	position = at - Vector2(0.0, ABOVE_GROUND)
	_stump = stump
	(step.shape as RectangleShape2D).size = (stump * Vector2(2.0, 1.0)).max(Vector2.ONE)
	step.position = Vector2(_goal, stump.y * -0.5)
	step.disabled = stump.y == 0.0
	if is_there:
		settle()
	return by


## stays this far on the left of where he will stop until he may enter
func wait_outside(away: float) -> void:
	_x = _goal - away
	_last_x = _x
	_waits = true
	is_there = false


func enter() -> void:
	_waits = false
	_speed = SPEED


## there at once
func settle() -> void:
	_waits = false
	_x = _goal
	_last_x = _x
	_speed = 0.0
	_height = _stump.y
	_rise = 0.0
	_in_air = false
	_figure.rig.reset_pose(_stand(), 1.0)
	is_there = true
	arrived.emit()


func feet() -> Vector2:
	return origin + Vector2(lerpf(_last_x, _x, Engine.get_physics_interpolation_fraction()), 0.0)


func goal() -> Vector2:
	return origin + Vector2(_goal, 0.0)


func _physics_process(delta: float) -> void:
	var wanted := 0.0 if _waits else _way * SPEED if _way != 0.0 else _homing()
	var braking := absf(wanted) < absf(_speed) or signf(wanted) != signf(_speed)
	var before := _speed
	_speed = move_toward(_speed, wanted, (BRAKE if braking else PUSH) * delta)
	_last_x = _x
	_x += (before + _speed) * 0.5 * delta
	_climb(delta)
	var input := _figure.rig.input
	input.tick += 1
	input.position = _stand()
	input.velocity = Vector2(_speed, -_rise)
	input.acceleration = Vector2((_speed - before) / delta, 0.0)
	input.on_floor = not _in_air
	input.steer = signf(wanted)
	_figure.rig.step(delta)
	if not is_there and not _waits and _way == 0.0 and _speed == 0.0 and not _in_air:
		is_there = true
		arrived.emit()


# onto the stump and off it
func _climb(delta: float) -> void:
	var ground := _stump.y if absf(_x - _goal) <= _stump.x else 0.0
	if not _in_air:
		var hops := _way == 0.0 and _height < _stump.y and absf(_goal - _x) <= HOP_RUN and not _waits
		if hops:
			_rise = HOP
		_in_air = hops or _height > ground
	if not _in_air:
		return
	var before := _rise
	_rise -= GRAVITY * delta
	_height += (before + _rise) * 0.5 * delta
	if _rise <= 0.0 and _height <= ground:
		_height = ground
		_rise = 0.0
		_in_air = false


func _stand() -> Vector2:
	return Vector2(_x, -ABOVE_GROUND - _height)


func _homing() -> float:
	var left := _goal - _x
	return 0.0 if absf(left) < 0.5 else signf(left) * minf(sqrt(2.0 * BRAKE * absf(left)), SPEED)
