extends "res://nodes/player/rig/modes/rig_mode.gd"
## On the floor: the stepper plants the feet, the body sinks onto every footfall and rises between them, leans into
## speed, and side-on the arms swinging past the chest against each other. A hard turn skids: the
## body sits back over the feet.

const ArmSwing := preload("res://core/rig/arm_swing.gd")
const SKID_SPEED := 80.0
const RUN_SPEED := 220.0
const BOB_SPEED := 60.0
const RUN_LEAN := 3.0
const ACCEL_LEAN := 1.0 / 900.0
## The body sinks onto each footfall and rises between them, more at speed (px).
const FOOTFALL_DROP := 2.6
const FLIGHT_RISE := 1.8
const BREATH := 0.9


func _enter() -> void:
	var fall: float = host.input.velocity.y
	if fall > 40.0:
		host.body.land(fall)


func pose(intent: Intent, input: MotionInput, body: Body, _delta: float) -> void:
	var speed := absf(input.velocity.x)
	var ratio := clampf(speed / RUN_SPEED, 0.0, 1.0)
	if input.steer * input.velocity.x < 0.0 and speed > SKID_SPEED:
		_skid(intent, input, body)
		return
	if input.steer != 0.0:
		intent.facing = signf(input.steer)
	elif speed > SKID_SPEED:
		intent.facing = signf(input.velocity.x)
	var stepper := body.legs.stepper
	var moving := clampf(speed / BOB_SPEED, 0.0, 1.0)
	var footfall := stepper.footfall()
	var bob := (footfall * FOOTFALL_DROP - (1.0 - footfall) * FLIGHT_RISE * ratio) * body.style.bob
	intent.crouch = sin(input.tick * 0.07) * BREATH * (1.0 - moving) + bob * moving * (0.5 + 0.5 * ratio)
	intent.lean = RUN_LEAN * ratio + clampf(input.acceleration.x * intent.facing * ACCEL_LEAN, -1.5, 1.5)
	var swing: ArmSwing = host.arm_swing
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var shape := swing.shape(stepper.step_offset(1) * side, ratio) if intent.turned else swing.rest()
		var forward := intent.facing if intent.turned else side * intent.facing
		intent.arm_shapes[i] = shape
		intent.hands[i] = body.shoulders[i] + Vector2(shape[1].x * forward, shape[1].y) * Body.PIXEL
	intent.hand_follow = lerpf(16.0, 34.0, ratio)
	intent.hand_bounce = 0.65


func _skid(intent: Intent, input: MotionInput, body: Body) -> void:
	intent.facing = signf(input.velocity.x)
	intent.turned = true
	intent.crouch = Body.PIXEL
	intent.lean = -Body.PIXEL * 1.2
	for i in 2:
		intent.hands[i] = body.shoulders[i] + Vector2(-Body.PIXEL * intent.facing, -Body.PIXEL * 0.5)
	intent.hand_follow = 14.0
