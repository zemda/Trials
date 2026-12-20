extends "res://nodes/player/rig/modes/rig_mode.gd"
## On a rope: hands up the rope over the head, the head leans the way the rope runs and the legs trail the swing.

const TRAIL := 6.0
## How far up the line from the grip each hand holds, near hand first (px).
const HOLDS: Array[float] = [10.0, 7.0]


func pose(intent: Intent, input: MotionInput, _body: Body, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	var up := input.rope_up
	intent.lean = up.x * intent.facing * Body.UNIT * 1.5
	raise_hands(intent, input.rope_grip, up)
	trail_legs(intent, input, TRAIL)


static func raise_hands(intent: Intent, grip: Vector2, up: Vector2) -> void:
	for i in 2:
		intent.hands[i] = grip + up * HOLDS[i]
		intent.gripping[i] = 1


static func trail_legs(intent: Intent, input: MotionInput, follow: float) -> void:
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = follow
	var swing := clampf(input.velocity.x * intent.facing / 300.0, -1.0, 1.0) * Body.UNIT
	intent.foot_targets[0] = Vector2(0.5 * Body.UNIT - 1.5 * swing, 4.8 * Body.UNIT)
	intent.foot_targets[1] = Vector2(-0.5 * Body.UNIT - 1.2 * swing, 5.2 * Body.UNIT)
