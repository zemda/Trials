extends RefCounted
## The hook leaves on the press tick, so the throw cannot wind up first: the near arm cocks for two ticks while the head
## flies, then its fist holds the line where it leaves the body until the hook bites, and points after it when it
## comes back.

const Intent := preload("res://core/rig/rig_intent.gd")
const MotionInput := preload("res://nodes/player/rig/motion_input.gd")
const Body := preload("res://nodes/player/rig/rig_body.gd")

const COCK_TICKS := 2
const RECOVER_TICKS := 8
const REACH := 8.0
## where the fist holds the flying line, in px along it from where it starts
const HOLD := 12.0

var _ticks := -1
var _recover := 0
var _was := MotionInput.Hook.NONE
var _direction := Vector2.RIGHT


func apply(intent: Intent, input: MotionInput, body: Body) -> void:
	if input.hook == MotionInput.Hook.FLYING and _was != MotionInput.Hook.FLYING:
		_ticks = 0
		_recover = RECOVER_TICKS
	_was = input.hook
	if _ticks < 0:
		return
	if input.hook == MotionInput.Hook.ATTACHED:
		_ticks = -1
		return
	if input.hook == MotionInput.Hook.FLYING:
		_direction = input.hook_direction()
	else:
		_recover -= 1
		if _recover <= 0:
			_ticks = -1
			return
	var shoulder := body.shoulders[0]
	if _ticks < COCK_TICKS:
		intent.reach(0, shoulder - _direction * 4.0 + Vector2(0.0, -2.0))
		intent.hand_follow = 30.0
	elif input.hook == MotionInput.Hook.FLYING:
		intent.hands[0] = input.hook_from + _direction * HOLD
		intent.gripping[0] = 1
	else:
		intent.reach(0, shoulder + _direction * REACH)
		intent.hand_follow = 16.0
		intent.hand_bounce = 0.35
	if absf(_direction.x) > 0.2 and input.on_floor:
		intent.facing = signf(_direction.x)
	intent.lean += 1.0
	_ticks += 1
