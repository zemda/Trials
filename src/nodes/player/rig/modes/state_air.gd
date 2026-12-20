extends "res://nodes/player/rig/modes/rig_mode.gd"
## In the air: the feet trail the push off, then tuck under the body on the way up, hang on the way down and reach for
## the ground just before it. Arms go up with the jump and out in a fall; a long fall paddles.

const RISE_SPEED := 300.0
const FALL_SPEED := 420.0
const REACH_DOWN := 30.0
const PADDLE_AFTER := 0.45
const PADDLE_RATE := 14.0
const TRAIL := 1.5

## per foot in pixels from its hip, one forward and high, the other back and low so the legs never merge
const TUCK: Array[Vector2] = [Vector2(2.0, 1.0), Vector2(-1.5, 2.0)]
const HANG: Array[Vector2] = [Vector2(1.0, 3.2), Vector2(-1.5, 2.7)]

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	var rise: float = -host.input.velocity.y
	if rise > 60.0:
		host.body.take_off(rise)


func pose(intent: Intent, input: MotionInput, body: Body, delta: float) -> void:
	_time += delta
	intent.facing = steer_facing(input, intent.facing)
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = 10.0
	var px := Body.PIXEL
	var rising := clampf(-input.velocity.y / RISE_SPEED, 0.0, 1.0)
	var falling := clampf(input.velocity.y / FALL_SPEED, 0.0, 1.0)
	var trail := clampf(input.velocity.x * intent.facing / 220.0, -1.0, 1.0)
	intent.lean = trail * px * 0.5
	for i in 2:
		intent.foot_targets[i] = TUCK[i].lerp(HANG[i], 1.0 - rising) * px
		intent.foot_targets[i].x += (side_of(i) * falling * 0.8 - trail * TRAIL) * px
	if input.velocity.y > 0.0 and body.ground_distance < REACH_DOWN:
		intent.foot_targets[0] = Vector2(1.5 * px, 3.0 * px)
		intent.foot_targets[1] = Vector2(-1.5 * px, 3.0 * px)
		intent.foot_follow = 18.0
	var paddle := clampf((_time - PADDLE_AFTER) * 3.0, 0.0, 1.0) * falling
	var wave := sin(_time * PADDLE_RATE)
	intent.foot_targets[0] += Vector2(0.0, -wave * px) * paddle
	intent.foot_targets[1] += Vector2(0.0, wave * px) * paddle
	for i in 2:
		var side := side_of(i)
		var up := Vector2((0.8 * side) * px, -3.0 * px)
		var out := Vector2(3.0 * side * px, 0.5 * px)
		var hand := up.lerp(out, falling) + Vector2(0.0, wave * side * px) * paddle
		intent.hands[i] = body.shoulders[i] + hand * Vector2(intent.facing, 1.0)
	intent.hand_follow = 14.0
	intent.hand_bounce = 0.45


static func side_of(i: int) -> float:
	return 1.0 if i == 0 else -1.0
