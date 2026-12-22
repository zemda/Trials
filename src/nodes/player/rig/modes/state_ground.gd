extends RigMode
## he turns to where he steers at once while the feet still brake the old way

@export var run_lean := 1.3
@export var turn_lean := 6.0
@export var brake_sink := 3.0
## how much of the turn to the side each stride takes back
@export_range(0.0, 1.0) var twist := 0.3
@export_group("Hard landing", "hard_")
## where it starts to be one, and one that takes all he has (px/s)
@export var hard_speed := Vector2(420.0, 600.0)
@export var hard_crouch := 5.0
@export var hard_time := 0.32
@export var hard_hands: Array[Vector2] = [Vector2(5.5, 1.5), Vector2(-5.5, 1.5)]
@export_group("Shoved", "shoved_")
## leaning against what pushes him along (px/s, rad)
@export var shoved_speed := 3.0
@export var shoved_tilt := 0.13
@export_group("Pushing", "push_")
@export var push_tilt := 0.18
## further off the wall to push against it (px)
@export var push_off := 1.5
@export var push_stance := 4.0
@export var push_reach := 16.0
## the pushing hand over its shoulder (px)
@export var push_up := 3.0

const COAST_SPEED := 80.0

var _hit := 0.0
var _time := 0.0


func _enter() -> void:
	_hit = smoothstep(hard_speed.x, hard_speed.y, maxf(host.body.fall_speed, host.input.velocity.y))
	_time = 0.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_time += delta
	var speed := absf(input.velocity.x)
	if input.steer != 0.0:
		intent.facing = signf(input.steer)
	elif speed > COAST_SPEED:
		intent.facing = signf(input.velocity.x)
	var stepper := body.legs.stepper
	if stepper.walking:
		_swing_arms(intent, body, stepper)
	elif input.steer == 0.0 and speed > shoved_speed and speed <= stepper.settings.still_speed:
		intent.tilt = -signf(input.velocity.x) * shoved_tilt
		intent.crouch = 1.0
	elif speed > DRIFT:
		intent.crouch = brake_sink * minf(speed / COAST_SPEED, 1.0)
		if input.velocity.x * intent.facing < 0.0:
			intent.lean = turn_lean
	if input.wall * input.steer > 0.0:
		_push(intent, input, body)
	if _hit > 0.0 and _time < hard_time:
		_give_way(intent, body, _hit * (1.0 - smoothstep(0.0, hard_time, _time)))


func _swing_arms(intent: RigIntent, body: RigBody, stepper: GaitStepper) -> void:
	var swing := (host as PlayerRig).arm_swing
	var pace := stepper.pace
	intent.lean = run_lean * pace
	intent.hand_follow = lerpf(6.0, 9.0, pace)
	for i in 2:
		var forward := stepper.leg_swing(1 - intent.side_of(i))
		intent.hands[i] = body.shoulder(intent, i) + swing.hand(i == 0, forward, pace) * Vector2(intent.facing, 1.0)
		if i == 0:
			intent.turn -= twist * (forward + 1.0) * 0.5


func _push(intent: RigIntent, input: MotionInput, body: RigBody) -> void:
	var from := body.shoulder(intent, 0) - Vector2(0.0, push_up)
	var wall := input.wall_face
	if is_nan(wall):
		wall = (host as PlayerRig).probe.wall_at(from, input.wall * push_reach)
	if not is_finite(wall):
		return
	intent.shift.x = -input.wall * push_off
	intent.tilt = input.wall * push_tilt
	intent.turn = 0.8
	intent.stance = push_stance
	intent.hands[0] = Vector2(wall - input.wall * 2.0, from.y)
	intent.gripping[0] = 1


func _give_way(intent: RigIntent, body: RigBody, left: float) -> void:
	intent.crouch += hard_crouch * left
	intent.eyes_shut = left > 0.5
	if left > 0.3 and not body.legs.stepper.walking:
		for i in 2:
			place_hand(intent, body, i, hard_hands[i])
