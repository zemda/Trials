extends RigMode
## the arms are the wings: they bank with the way he goes and rock slowly, the legs trail

## tilt at full speed, and how fast that is (rad, px/s)
@export var bank := 0.34
@export var bank_speed := 170.0
@export var rock := 0.09
@export var rock_rate := 2.4
## cells
@export var hands: Array[Vector2] = [Vector2(7.4, -1.8), Vector2(-7.4, -1.8)]
@export var feet: Array[Vector2] = [Vector2(-0.4, 8.8), Vector2(-1.8, 9.4)]

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_time += delta
	intent.facing = steer_facing(input, intent.facing)
	var way := clampf(input.velocity.x / bank_speed, -1.0, 1.0)
	intent.turn = 0.5 + 0.4 * absf(way)
	intent.tilt = bank * way + rock * sin(_time * rock_rate)
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 3.2
	intent.foot_damping = 0.45
	intent.hand_follow = 5.0
	intent.hand_damping = 0.55
	for i in 2:
		intent.foot_targets[i] = feet[i].rotated(intent.tilt * intent.facing) * RigPose.CELL
		place_hand(intent, body, i, hands[i].rotated(intent.tilt * intent.facing))
