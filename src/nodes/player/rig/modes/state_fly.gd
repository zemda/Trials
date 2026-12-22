extends RigMode
## moved by hand he stands in the air and leans a little where he goes

@export var lean := 1.05
@export var top_speed := 220.0


func pose(intent: RigIntent, input: MotionInput, _body: RigBody, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	intent.turn = 0.5
	intent.lean = clampf(input.velocity.x * intent.facing / top_speed, -1.0, 1.0) * lean
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 30.0
	intent.foot_targets.fill(Vector2(0.0, LegPair.LENGTH))
	intent.hand_follow = 16.0
	intent.hand_damping = 0.65
