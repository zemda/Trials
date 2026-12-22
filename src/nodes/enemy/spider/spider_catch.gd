class_name SpiderCatch
extends RefCounted
## what it carries, somebody wrapped in silk. he turns round himself, kicks against it and has one hand out

const TURNS := 36
## how he lies when nothing turns him, the heavy side down
const LIES := TAU * 2.0 / TURNS
const ROLLS := 62.0
## a thread he hangs on is twisted and turns his face back to the front
const TWISTS := 30.0
## what stops the turning, on a thread and on its back
const DRAG := Vector2(2.0, 5.0)
## of him, from his middle: along, across and out of the picture
const SHOULDER := Vector3(1.0, 0.8, 5.2)
const ARM := 5.2
const HAND := 3.4
const WEIGHT := 900.0
const LIMP := 0.965
const REACHES := 1500.0
## every step shakes him, so he never stays lying on his head
const SHAKES := 0.002
## share of its way an arm keeps when it drags over the ground, and how fast it comes to lie past his head (px/s)
const DRAGS := 0.4
const LAYS := 14.0
const BLOW := 0.2
const ROUND := 5.6

var turn := LIES
var spin := 0.0
var shoulder := Vector2.ZERO
var wrist := Vector2.ZERO
var fingers := Vector2.ZERO
var behind := false
## how far a blow pushes the silk out, and where
var bulge := 0.0
var bulge_at := Vector2.ZERO
var open := false

var _was_wrist := Vector2.ZERO
var _was_fingers := Vector2.ZERO
var _blows := 0
var _blow := INF


func settle(seat: Transform2D) -> void:
	turn = LIES if seat.y.y >= 0.0 else LIES + PI
	spin = 0.0
	_blows = 0
	_blow = INF
	_find_shoulder(seat)
	wrist = shoulder + Vector2(0.0, ARM)
	fingers = wrist + Vector2(0.0, HAND)
	_was_wrist = wrist
	_was_fingers = fingers


func picture() -> int:
	return posmod(roundi(turn / TAU * TURNS), TURNS)


func struggle(blows: int) -> void:
	_blows = blows
	_blow = INF


## true in the tick a blow lands
func step(seat: Transform2D, pull: Vector2, ground: float, dice: RandomNumberGenerator, delta: float) -> bool:
	var across := seat.y.y
	var flat := absf(across)
	spin += (-ROLLS * across * sin(turn - LIES) - TWISTS * (1.0 - flat) * sin(turn) - lerpf(DRAG.x, DRAG.y, flat) * spin) * delta
	turn += spin * delta
	_find_shoulder(seat)
	var carried := wrist
	wrist = _hang(wrist, _was_wrist, shoulder, ARM, pull, seat, ground, delta)
	_was_wrist = carried
	carried = fingers
	fingers = _hang(fingers, _was_fingers, wrist, HAND, pull, seat, ground, delta)
	_was_fingers = carried
	return _kick(dice, delta)


func jerk(by: Vector2) -> void:
	_was_fingers -= by
	_was_wrist -= by * 0.5


func _find_shoulder(seat: Transform2D) -> void:
	var c := cos(turn)
	var s := sin(turn)
	shoulder = seat * Vector2(SHOULDER.x, SHOULDER.y * c + SHOULDER.z * s)
	behind = SHOULDER.z * c - SHOULDER.y * s < 0.0


## ground is how far under his middle something lies he cannot reach through
func _hang(at: Vector2, was: Vector2, from: Vector2, long: float, pull: Vector2, seat: Transform2D, ground: float, delta: float) -> Vector2:
	var to := at + (at - was) * LIMP + pull * delta * delta
	var deep := (to - seat.origin).dot(seat.y) - ground
	if deep > 0.0:
		to = at.lerp(to, DRAGS) - seat.x * LAYS * delta
		to -= seat.y * maxf((to - seat.origin).dot(seat.y) - ground, 0.0)
	return from + (to - from).normalized() * long


func _kick(dice: RandomNumberGenerator, delta: float) -> bool:
	if _blow < BLOW:
		_blow += delta
		bulge = sin(PI * minf(_blow / BLOW, 1.0))
		open = true
		return false
	bulge = 0.0
	open = false
	if _blows == 0:
		return false
	_blows -= 1
	_blow = 0.0
	bulge_at = Vector2(dice.randf_range(-4.5, 5.0), ROUND * (1.0 if dice.randf() < 0.5 else -1.0))
	spin += dice.randf_range(1.5, 3.5) * signf(dice.randf() - 0.5)
	return true
