class_name ArmPair
extends RefCounted
## a free hand is a weight on a spring, one that grips closes in on its hold and then stays exactly there

const LENGTH := 7.0 * RigPose.CELL
const REACH := 8.0 * RigPose.CELL
## a hand this far from hanging has its elbow fully free (px)
const LOOSE := 4.0
## which way the elbow gives, left and right
const ELBOWS: Array[Vector2] = [Vector2(-1.0, 0.6), Vector2(1.0, 0.6)]
const GRAB_TICKS := 6
## how fast an arm that held on to something further away gets back to its reach, per tick
const LET_GO := 0.86
## until then arms that hold nothing at all sink this much slower
const SLACK := 0.4
const FIST := 4.0 * RigPose.CELL

var hands := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var elbows := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
## 1 once a hand has closed in on what it holds
var gripping := PackedByteArray([0, 0])
## where a hanging hand is from its shoulder
var rests := PackedVector2Array([
		RigLayout.HAND_REST * Vector2(-RigPose.CELL, RigPose.CELL), RigLayout.HAND_REST * RigPose.CELL])

var _springs: Array[RigSpringVector] = [RigSpringVector.new(), RigSpringVector.new()]
var _grab_left := PackedInt32Array([GRAB_TICKS, GRAB_TICKS])
var _grabbed := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _reach := PackedFloat32Array([REACH, REACH])
var _shoulders := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _hanging := rests[1].length()


func reset(shoulders: PackedVector2Array) -> void:
	for side in 2:
		_shoulders[side] = shoulders[side]
		_springs[side].snap(shoulders[side] + rests[side])
		hands[side] = _springs[side].value
		_grab_left[side] = GRAB_TICKS
		gripping[side] = 0


## for hands that change to another hold, they close in on it as on the first one
func regrip() -> void:
	_grab_left.fill(GRAB_TICKS)


func update(intent: RigIntent, shoulders: PackedVector2Array, floor_y: float, room: RigRoom, delta: float) -> void:
	var front := intent.side_of(0)
	var follow := intent.hand_follow
	var damping := intent.hand_damping
	var holds := intent.gripping[0] + intent.gripping[1] > 0
	for side in 2:
		var limb := 0 if side == front else 1
		var shoulder := shoulders[side]
		var carried := shoulder - _shoulders[side]
		_shoulders[side] = shoulder
		var rest := shoulder + rests[side]
		var hand := intent.hands[limb]
		if intent.gripping[limb] == 1:
			hand = _grab(side, hand, carried, delta)
		else:
			var spring := _springs[side]
			spring.frequency = follow if holds or _reach[side] <= REACH else follow * SLACK
			spring.damping = damping
			hand = _reined_in(side, spring.step(rest if hand == RigIntent.HANGING else hand, delta, carried))
			hand = Vector2(room.fit(hand.x, FIST * 0.5), minf(hand.y, floor_y - FIST))
		hands[side] = hand
		var loose := clampf(hand.distance_to(rest) / LOOSE, 0.0, 1.0)
		var sway := (hand - shoulder).normalized().orthogonal().dot(ELBOWS[side])
		elbows[side] = TwoBone.bow(shoulder, hand, lerpf(_hanging, LENGTH, loose), clampf(sway, -1.0, 1.0))


func _reined_in(side: int, hand: Vector2) -> Vector2:
	_grab_left[side] = GRAB_TICKS
	gripping[side] = 0
	var reach := maxf(REACH, _reach[side] * LET_GO)
	_reach[side] = reach
	var out := hand - _shoulders[side]
	if out.length_squared() > reach * reach:
		hand = _shoulders[side] + out.limit_length(reach)
		_springs[side].value = hand
	return hand


func _grab(side: int, at: Vector2, carried: Vector2, delta: float) -> Vector2:
	var was := hands[side]
	var left := _grab_left[side]
	var off := was - (_grabbed[side] if left < GRAB_TICKS else at - carried)
	var hand := at + off * (1.0 - 1.0 / maxi(left, 1))
	_grabbed[side] = at
	_grab_left[side] = maxi(left - 1, 0)
	gripping[side] = int(left < 2)
	_springs[side].snap(hand, (hand - was) / delta)
	_reach[side] = hand.distance_to(_shoulders[side])
	return hand
