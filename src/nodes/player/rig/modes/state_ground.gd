extends "res://nodes/player/rig/modes/rig_mode.gd"
## On the floor: the stepper plants the feet, the body bobs on every footfall, the head leans into speed and the arms
## pump against the legs. A hard turn skids: the body sits back over the feet.

const SKID_SPEED := 80.0
const RUN_SPEED := 220.0
const RUN_LEAN := 2.4
const ACCEL_LEAN := 1.0 / 900.0
const ARM_SWING := 4.5
const STRIDE_BOB := 1.0
## stance of the first foot ends about here in the cycle
const MID_STANCE := 0.15
const BREATH := 0.9
const SWAY := 0.5
const SWAY_RATE := 0.07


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
	var cycle := TAU * body.legs.stepper.phase
	var bob := 0.5 + 0.5 * cos(2.0 * (cycle - TAU * MID_STANCE))
	intent.crouch = sin(input.tick * 0.07) * BREATH * (1.0 - ratio) + bob * STRIDE_BOB * ratio
	intent.lean = RUN_LEAN * ratio + clampf(input.acceleration.x * intent.facing * ACCEL_LEAN, -1.5, 1.5)
	for i in 2:
		var swing := -cos(cycle + PI * i) * ARM_SWING * ratio
		var sway := sin(input.tick * SWAY_RATE + PI * i) * SWAY * (1.0 - ratio)
		intent.hands[i] = body.shoulders[i] + Body.HAND_REST + Vector2(swing * intent.facing, sway - absf(swing) * 0.4)
	intent.hand_follow = lerpf(8.0, 18.0, ratio)
	intent.hand_bounce = 0.8


func _skid(intent: Intent, input: MotionInput, body: Body) -> void:
	intent.facing = signf(input.velocity.x)
	intent.crouch = Body.PIXEL
	intent.lean = -Body.PIXEL * 1.2
	for i in 2:
		intent.hands[i] = body.shoulders[i] + Vector2(-Body.PIXEL * intent.facing, -Body.PIXEL * 0.5)
	intent.hand_follow = 14.0
