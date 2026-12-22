class_name ThrowGesture
extends Node
## the hook leaves on the press, so the arm cocks while its head already flies

@export var cock_ticks := 2
@export var recover_ticks := 8
## cells
@export var reach := 7.5
## how far along the line the fist is (px)
@export var hold := 13.0
## cells the head gives way so the line passes beside it, thrown level and thrown straight up
@export var lean_level := 1.0
@export var lean_up := -7.0

## from the press until the arm is back
var active := false

var _ticks := 0
var _recover := 0
var _was := MotionInput.Hook.NONE
var _direction := Vector2.RIGHT


func apply(intent: RigIntent, input: MotionInput, body: RigBody) -> void:
	if input.hook == MotionInput.Hook.FLYING and _was != MotionInput.Hook.FLYING:
		active = true
		_ticks = 0
		_recover = recover_ticks
	_was = input.hook
	if input.hook == MotionInput.Hook.ATTACHED:
		active = false
	if not active:
		return
	var flying := input.hook == MotionInput.Hook.FLYING
	if flying:
		_direction = input.hook_direction()
	else:
		_recover -= 1
		if _recover <= 0:
			active = false
			return
	if absf(_direction.x) > 0.2 and input.on_floor:
		intent.facing = signf(_direction.x)
	var shoulder := body.shoulder(intent, 0)
	if _ticks < cock_ticks:
		intent.hands[0] = shoulder - _direction * 4.0 + Vector2(0.0, -2.0)
		intent.hand_follow = 30.0
	elif flying:
		intent.hands[0] = input.hook_from + _direction * hold
		intent.gripping[0] = 1
	else:
		intent.hands[0] = shoulder + _direction * reach * RigPose.CELL
		intent.hand_follow = 16.0
		intent.hand_damping = 0.35
	intent.arms_up = flying
	intent.lean += lerpf(lean_level, lean_up, maxf(-_direction.y, 0.0))
	_ticks += 1
