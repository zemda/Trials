class_name CameraLead
extends RefCounted

const SECONDS_AHEAD := 0.6
const EASE_IN := 0.4
const EASE_OUT := 0.2
const MAX_SHARE := 0.3
const WALKING := 20.0
## share of his own speed at which the look ahead of a ride wears off, so the view never turns back on him
const WEARS_OFF := 0.7

var offset := Vector2.ZERO
## of the ground that carries him, whoever moves it says so every tick
var ride := Vector2.ZERO

var _player: Player
var _hook: GrapplingHook
var _target := Vector2.ZERO
var _rode := false


func _init(player: Player, hook: GrapplingHook) -> void:
	_player = player
	_hook = hook


func reset() -> void:
	offset = Vector2.ZERO
	_target = Vector2.ZERO


func stop() -> void:
	_target = Vector2.ZERO


## the offset is in the picture, where a hall that hangs upside down has its down on top
func update(delta: float, view: Vector2, picture := Transform2D.IDENTITY) -> void:
	var carry := picture.basis_xform(_hook.carry_velocity() + ride)
	_rode = ride != Vector2.ZERO or _rode and carry == Vector2.ZERO
	ride = Vector2.ZERO
	if carry != Vector2.ZERO:
		var reach := view * MAX_SHARE
		_target = (carry * SECONDS_AHEAD).clamp(-reach, reach)
	elif _hook.is_hooked() or (_player.is_on_floor() and absf(_player.velocity.x) > WALKING):
		_target = Vector2.ZERO
	var ease_time := EASE_OUT if _target == Vector2.ZERO else EASE_IN
	var before := offset
	offset = offset.lerp(_target, 1.0 - exp(-delta / ease_time))
	if _rode and _target == Vector2.ZERO:
		var his := picture.basis_xform(_player.velocity)
		for axis in 2:
			if his[axis] * before[axis] > 0.0:
				offset[axis] = move_toward(before[axis], offset[axis], absf(his[axis]) * WEARS_OFF * delta)
