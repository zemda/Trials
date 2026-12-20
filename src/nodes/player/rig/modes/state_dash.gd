extends "res://nodes/player/rig/modes/rig_mode.gd"
## Dashing: stretched along the heading, head thrown forward, legs and arms streaming out behind.

const LEAN := 4.0
const LEG_TRAIL := 4.5
const ARM_TRAIL := 3.5


func pose(intent: Intent, input: MotionInput, body: Body, _delta: float) -> void:
	var heading := input.velocity.normalized() if input.velocity.length() > 1.0 else Vector2(intent.facing, 0.0)
	if absf(heading.x) > 0.2:
		intent.facing = signf(heading.x)
	var px := Body.PIXEL
	var trail := -heading
	var behind := Vector2(trail.x * intent.facing, trail.y)
	var across := Vector2(-behind.y, behind.x)
	intent.lean = LEAN * px * absf(heading.x)
	intent.turned = absf(heading.x) > 0.5
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = 20.0
	intent.foot_targets[0] = behind * LEG_TRAIL * px + across * 0.7 * px
	intent.foot_targets[1] = behind * (LEG_TRAIL - 1.0) * px - across * 0.7 * px
	for i in 2:
		var stagger := across * (1.0 if i == 0 else -1.0) * 0.6 * px
		intent.hands[i] = body.shoulders[i] + (trail * (ARM_TRAIL - i) * px + stagger)
	intent.hand_follow = 22.0
	intent.hand_bounce = 0.3
