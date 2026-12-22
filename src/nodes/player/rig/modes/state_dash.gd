extends RigMode
## the head leads and everything else streams out behind, straight down he dives feet first with the arms thrown up

@export var lean := 8.4
## of the tick before the dash takes off (px)
@export var duck := 2.0
## cells
@export var leg := 11.5
@export var legs_apart := 0.14
@export var arm := 7.0
@export var arms_wide := 4.5

const SLOW := 60.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	if input.velocity.length() < SLOW:
		intent.crouch = duck
		return
	var heading := input.velocity.normalized()
	if absf(heading.x) > 0.2:
		intent.facing = signf(heading.x)
	var back := -heading.x * intent.facing
	intent.look = body.spine.head + heading * 60.0
	intent.lean = lean * absf(heading.x)
	intent.turn = 1.0 if absf(heading.x) > 0.5 else 0.5
	intent.stretched = true
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 20.0
	intent.hand_follow = 22.0
	intent.hand_damping = 0.4
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		intent.foot_targets[i] = Vector2(back + side * legs_apart, absf(heading.y)) * (leg * RigPose.CELL - i * 2.0)
		var wide := arms_wide * RigPose.CELL * maxf(heading.y, 0.25 * absf(heading.y))
		var hand := Vector2(back, -heading.y * 0.7) * arm * RigPose.CELL + Vector2(side * wide, side)
		intent.hands[i] = body.shoulder(intent, i) + hand * Vector2(intent.facing, 1.0)
