extends RigMode
## Moved by hand in fly mode: the figure holds its standing pose in the air, leaning a little where it goes.

const LEAN := RigBody.PIXEL * 0.5
const TOP_SPEED := 220.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	intent.turned = false
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 30.0
	intent.lean = clampf(input.velocity.x * intent.facing / TOP_SPEED, -1.0, 1.0) * LEAN
	var swing: ArmSwing = host.arm_swing
	for i in 2:
		intent.foot_targets[i] = body.standing_foot(i)
		place_arm(intent, body, i, swing.rest())
	intent.hand_follow = 16.0
	intent.hand_bounce = 0.65
