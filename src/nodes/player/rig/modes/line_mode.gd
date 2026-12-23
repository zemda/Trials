class_name LineMode
extends RigMode
## flung above what the line hangs from he holds on with one hand and balances with the other

@export_range(0.0, 1.5) var max_tilt := 0.65
## how much lower than standing he hangs (px)
@export var sink := 3.5
## the line passes this far beside the middle of the body, so it leaves the face free (px)
@export var beside := 6.6
## px more the flatter it is, for the head stays upright
@export var beside_flat := 8.0
@export_group("Lower fist", "hold_")
## how far up the line it holds (px): over the head, beside it, and with the line leading down
@export var hold_up := 20.0
@export var hold_side := 15.0
@export var hold_down := 9.0
@export_group("Free limbs")
## cells, the hand from its shoulder and outwards
@export var balance := Vector2(5.5, -3.0)
@export var legs: Array[Vector2] = [Vector2(0.8, 8.8), Vector2(-0.8, 9.4)]
## px/s at which they trail half behind him on a tight line
@export var trails_at := 300.0
@export_group("Climbing fast", "fast_")
## up to here the arms do it alone (px/s), then the legs push against the line in turns
@export var fast_from := 100.0
@export var fast_at := 128.0
## cells, x towards the line
@export var fast_pushed: Array[Vector2] = [Vector2(2.4, 9.8), Vector2(2.6, 9.6)]
@export var fast_drawn: Array[Vector2] = [Vector2(0.6, 4.4), Vector2(3.6, 4.0)]
@export var fast_lean := 0.16
@export var fast_roll := 0.06

## the least he still weighs, so being flung does not turn him over
const LIGHT := 250.0
const HARDEST_PULL := 2200.0
## how much of the line has to lead down for one hand to let go, and up again for it to come back
const LEADS_DOWN := 0.25
const LEADS_UP := -0.05
const LOOK_SPEED := 160.0
const LOOK_AWAY := 0.75
## how far along a long line he looks (px)
const LOOK_UP := 200.0
## how far the line leans over the body before that swings through to its other side
const SWING_THROUGH := 0.12
const AHEAD := 0.06
## share of a tight line to the side from which the legs only hang
const SLANTED := 0.2
const GRIP := Vector2(0.0, -Climbable.GRIP_HEIGHT)
## px he hangs beside a line for one radian that he leans over to it
const LEANS_OVER := 32.0

var _pull := RigSpringVector.new(5.0, 1.0)
var _beside := RigSpring.new(3.5, 0.9)
var _fists := HandOverHand.new()
## from one fist to the other as they pull
var _heave := RigSpring.new(3.4, 0.5)
var _facing := 1.0
var _one_hand := false
## the side of the line the body hangs on
var _side := 1.0


func _enter() -> void:
	var input: MotionInput = host.input
	_one_hand = false
	_facing = signf(input.velocity.x) if absf(input.velocity.x) > DRIFT else steer_facing(input, host.body.facing)
	# the side it leans away from on its whole way
	var aside := input.line_end().x - input.position.x if input.tight else 0.0
	_side = -signf(aside) if absf(aside) > beside else _facing
	_beside.snap(0.0)
	_fists.reset()
	_heave.snap(0.0)
	_pull.snap(input.acceleration.limit_length(HARDEST_PULL))


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	var pull := _pull.step(input.acceleration.limit_length(HARDEST_PULL), delta)
	var weight := Vector2(0.0, RigBody.GRAVITY) - pull
	intent.facing = _facing
	var way := input.line_direction()
	var end := input.line_end()
	var length := maxf(input.position.distance_to(end), 1.0)
	var across := Vector2(-way.y, way.x) * signf(-way.y)
	var ahead := 0.0 if input.tight else input.velocity.x * AHEAD / length
	var off := across.dot(input.position + GRIP - input.line[0]) if input.tight else 0.0
	if absf(off) > 1.0:
		_side = signf(off)
	elif (way.x - ahead) * _side > SWING_THROUGH:
		_side = -_side
	# climbing along it he would look at nothing but the line
	var look := clampf(input.velocity.x / LOOK_SPEED, -1.0, 1.0) if not (input.tight and input.on_rope) else 0.0
	intent.turn = lerpf(LOOK_AWAY * _side, signf(look), absf(look)) * _facing
	var swung := atan2(-weight.x, maxf(weight.y, LIGHT))
	intent.tilt = clampf(atan2(way.x, absf(way.y)) - off / LEANS_OVER if input.tight else swung, -max_tilt, max_tilt)
	var trails := atan2(input.velocity.x, trails_at + absf(input.velocity.y)) if input.tight else intent.tilt
	var clear := beside * absf(way.y) + (beside_flat * absf(way.x) if input.tight and input.on_rope else 0.0)
	intent.shift = across * _beside.step(_side * maxf(clear - absf(off), 0.0), delta) - way * sink * (maxf(1.0 - 2.0 * absf(way.x), 0.0) if input.tight else 1.0)
	intent.stretched = true
	intent.arms_up = true
	intent.look = end if length < LOOK_UP else input.line_at(LOOK_UP)
	_hold_line(intent, input, body, way)
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 2.6
	intent.foot_damping = 0.35
	for i in 2:
		intent.foot_targets[i] = legs[i].rotated(trails * _facing) * RigPose.CELL
	_push_with_legs(intent, input, delta)


func _push_with_legs(intent: RigIntent, input: MotionInput, delta: float) -> void:
	var fast := smoothstep(fast_from, fast_at, absf(input.climbed) / delta)
	if input.tight:
		fast *= smoothstep(SLANTED, 0.0, absf(input.line_direction().x))
	var heave := _heave.step(fast if _fists.places[0] > _fists.places[1] else -fast, delta)
	if fast == 0.0:
		return
	for i in 2:
		var drawn := clampf(0.5 + (heave if i == 0 else -heave) * 0.5, 0.0, 1.0)
		var foot := fast_pushed[i].lerp(fast_drawn[i], drawn) * Vector2(-_side * _facing, 1.0) * RigPose.CELL
		intent.foot_targets[i] = intent.foot_targets[i].lerp(foot.rotated(intent.tilt * _facing), fast)
	intent.foot_follow = lerpf(intent.foot_follow, 7.0, fast)
	intent.foot_damping = lerpf(intent.foot_damping, 0.6, fast)
	intent.tilt += (fast_lean * _side + fast_roll * heave * _facing) * fast


func _hold_line(intent: RigIntent, input: MotionInput, body: RigBody, way: Vector2) -> void:
	var hold := lerpf(hold_side, hold_down if way.y > 0.0 else hold_up, way.y * way.y)
	_one_hand = way.y > (LEADS_UP if _one_hand else LEADS_DOWN) and not input.tight
	_fists.step(input.climbed if input.on_rope else 0.0)
	for i in 2:
		if _one_hand and intent.side_of(i) == int(_side > 0.0):
			place_hand(intent, body, i, balance * Vector2(1.0 if i == 0 else -1.0, 1.0))
			continue
		intent.hands[i] = input.line_at(hold + (0.0 if _one_hand else _fists.places[i]))
		intent.gripping[i] = int(_fists.moving != i)
