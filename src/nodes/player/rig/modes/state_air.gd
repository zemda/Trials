extends RigMode
## only a running jump throws the arms, a standing one keeps them down

## limbs in cells from where they start, the one on the side he faces first
@export var hop_feet: Array[Vector2] = [Vector2(0.6, 9.5), Vector2(-0.6, 9.8)]
@export var hang_feet: Array[Vector2] = [Vector2(1.0, 7.6), Vector2(-0.8, 8.4)]
@export_group("Running jump")
## from this speed on it is one (px/s)
@export var run_speed := 120.0
@export var run_lean := 1.6
@export var leap_feet: Array[Vector2] = [Vector2(4.5, 5.5), Vector2(-5.5, 10.0)]
@export var leap_hands: Array[Vector2] = [Vector2(7.6, -2.4), Vector2(-6.0, 2.0)]
@export var top_feet: Array[Vector2] = [Vector2(2.6, 6.8), Vector2(-2.2, 7.6)]
@export var top_hands: Array[Vector2] = [Vector2(4.6, 4.2), Vector2(-4.0, 4.6)]
@export var drop_feet: Array[Vector2] = [Vector2(4.2, 8.8), Vector2(-3.6, 8.0)]
@export var drop_hands: Array[Vector2] = [Vector2(6.4, -1.0), Vector2(-6.2, 0.4)]
@export_group("Long fall", "open_")
@export var open_after := 0.25
@export var open_time := 0.4
@export var open_hands: Array[Vector2] = [Vector2(6.8, -2.6), Vector2(-6.8, -2.0)]
## the limbs row slowly (rad/s)
@export var open_wave := 5.0
@export_group("Flung backwards", "flung_")
## the limbs stay behind, that is in front of him, and spread out for the fall
@export var flung_feet: Array[Vector2] = [Vector2(4.6, 8.0), Vector2(1.8, 9.4)]
@export var flung_hands: Array[Vector2] = [Vector2(6.0, 3.6), Vector2(-0.8, 4.4)]
@export var flung_drop_feet: Array[Vector2] = [Vector2(3.0, 8.8), Vector2(-1.6, 8.4)]
@export var flung_drop_hands: Array[Vector2] = [Vector2(6.0, 1.2), Vector2(-4.6, 3.0)]
@export var flung_tilt := 0.2
@export_group("Reaching", "reach_")
## this long before he lands the legs reach down (s)
@export var reach_time := 0.13
@export var reach_feet: Array[Vector2] = [Vector2(0.4, 9.4), Vector2(-0.4, 9.4)]
@export var reach_feet_running: Array[Vector2] = [Vector2(4.5, 9.2), Vector2(-5.0, 7.0)]
## and this close to a wall the front hand (px)
@export var reach_wall := 14.0

const RISE_SPEED := 260.0
const FALL_SPEED := 168.0
const TOWARDS_WALL := 40.0
## how far ahead of a fall the eyes go (s)
const LOOK_AHEAD := 0.4

var _time := 0.0
var _fallen := 0.0


func _enter() -> void:
	_time = 0.0
	_fallen = 0.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_time += delta
	_fallen = _fallen + delta if input.velocity.y > 0.0 else 0.0
	intent.facing = steer_facing(input, intent.facing)
	var along := clampf(input.velocity.x * intent.facing / run_speed, -1.0, 1.0)
	var forward := maxf(along, 0.0)
	var flung := maxf(-along, 0.0)
	var falling := smoothstep(-RISE_SPEED, FALL_SPEED, input.velocity.y)
	var top := 4.0 * falling * (1.0 - falling) * forward
	var open := smoothstep(open_after, open_after + open_time, _fallen)
	var wave := sin(_time * open_wave) * open
	intent.lean = run_lean * forward * (1.0 - 1.6 * falling)
	if open > 0.0 or forward * falling > 0.5:
		intent.look = input.position + input.velocity * LOOK_AHEAD
	intent.tilt = flung_tilt * flung * intent.facing
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 4.5
	intent.foot_damping = 0.6
	intent.hand_follow = 6.0
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var rising := hop_feet[i].lerp(leap_feet[i], forward)
		var hanging := hang_feet[i].lerp(drop_feet[i], maxf(forward, open))
		var foot := rising.lerp(hanging, falling).lerp(top_feet[i], top)
		foot = foot.lerp(flung_feet[i].lerp(flung_drop_feet[i], falling), flung)
		foot.y += wave * side
		intent.foot_targets[i] = foot * RigPose.CELL
		var calm := RigLayout.HAND_REST * Vector2(side, 1.0)
		var hand := calm.lerp(leap_hands[i].lerp(drop_hands[i], falling).lerp(top_hands[i], top), forward)
		hand = hand.lerp(flung_hands[i].lerp(flung_drop_hands[i], falling), flung)
		place_hand(intent, body, i, hand.lerp(open_hands[i] + Vector2(0.0, wave * side), open))
	_reach_down(intent, input, body, forward)
	_reach_for_wall(intent, input, body)


func _reach_for_wall(intent: RigIntent, input: MotionInput, body: RigBody) -> void:
	if input.velocity.x * intent.facing < TOWARDS_WALL:
		return
	var wall := body.room.wall(intent.facing)
	var shoulder := body.shoulder(intent, 0)
	if absf(wall - shoulder.x) < reach_wall:
		intent.hands[0] = Vector2(wall - intent.facing * 2.0, shoulder.y - 3.0)
		intent.hand_follow = 12.0


func _reach_down(intent: RigIntent, input: MotionInput, body: RigBody, forward: float) -> void:
	var fall := input.velocity.y
	if fall <= 0.0 or body.ground_distance > fall * reach_time:
		return
	intent.foot_follow = 11.0
	intent.foot_damping = 0.8
	for i in 2:
		intent.foot_targets[i] = reach_feet[i].lerp(reach_feet_running[i], forward) * RigPose.CELL
