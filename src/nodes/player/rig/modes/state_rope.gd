extends "res://nodes/player/rig/modes/rig_mode.gd"
## On a rope: hands up beside the head, the head leans the way the rope runs and the legs trail the swing.

const TRAIL := 6.0


func pose(intent: Intent, input: MotionInput, body: Body, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	var up := input.rope_up
	intent.lean = up.x * intent.facing * Body.PIXEL * 1.5
	raise_hands(intent, body)
	trail_legs(intent, input, TRAIL)


static func raise_hands(intent: Intent, body: Body) -> void:
	for i in 2:
		intent.hands[i] = body.at_cell(Body.HANG_CELLS[i])
		intent.gripping[i] = 1


static func trail_legs(intent: Intent, input: MotionInput, follow: float) -> void:
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = follow
	var swing := clampf(input.velocity.x * intent.facing / 300.0, -1.0, 1.0) * Body.PIXEL
	intent.foot_targets[0] = Vector2(0.5 * Body.PIXEL - 1.5 * swing, 2.5 * Body.PIXEL)
	intent.foot_targets[1] = Vector2(-0.5 * Body.PIXEL - 1.2 * swing, 3.0 * Body.PIXEL)
