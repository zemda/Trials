extends RigMode
## Slam dive: arms stretched up, legs straight down and held together, no lean.


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	var px := RigBody.PIXEL
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 20.0
	intent.foot_targets[0] = Vector2(0.9 * px, 3.5 * px)
	intent.foot_targets[1] = Vector2(-0.9 * px, 3.2 * px)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		intent.hands[i] = body.shoulders[i] + Vector2(side * 0.5 * px * intent.facing, -4.0 * px)
	intent.hand_follow = 20.0
	intent.hand_bounce = 0.2
