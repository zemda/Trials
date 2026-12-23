class_name HandBones
extends Node2D
## the arm as it stands in space: each bone is turned and shortened on its own, springs hold them together

const FORE := 142.0
const HAND := 114.0
const LONG := FORE + HAND
const FLAT := PI * 0.5
const TILT := 0.1
# folded at rest, open so many px above that
const FOLD := 0.3
const OPENS := 90.0
# how far the hand and the fingers stay behind a swing, per radian a second and at most
const DRAG := Vector2(0.008, 0.02)
const MOST := Vector2(0.13, 0.34)
# from the lying pose, to where it falls from and to where it slides off
const FROM := 1.5
const OFF := 0.7
# seconds till a sleeping hand is under water and till it floats up again
const DIVES := 0.16
const FLOATS := 0.8

@export var hangs: HandPose
@export var looms: HandPose
@export var lies: HandPose
@export var claws: HandPose
## out of the water where it will come down, the forearm lies that far from upright
@export var sleeps: HandPose
@export var drowsy := 1.95

# the frame of the hand as we see it
var wrist := Vector2.ZERO
var along := Vector2.UP
var across := Vector2.RIGHT
var inward := Vector2.RIGHT
var side := 1.0

var _elbow := Vector2.ZERO
var _reach := 1.0
var _turn := PI
var _was := PI
var _open := 0.0
var _long := FORE
var _rests := false
var _asleep := 1.0
var _clings := 0.0
var _clock := 0.0
var _splay := 0.0
var _last := 0.0
var _spread := 0.7
# as the fingers were laid last
var _palm := Transform2D.IDENTITY
var _fan := Vector3.ZERO
var _roll := RigSpring.new(9.0, 0.8)
var _back := RigSpring.new(3.6, 0.7)
var _bend := RigSpring.new(6.0, 0.45)
var _fold := RigSpring.new(6.0, 0.5)

@onready var _upper: Sprite2D = $Upper
@onready var _fore: Sprite2D = $Fore
@onready var _knob: Sprite2D = $Knob
@onready var _plate: Sprite2D = $Back
@onready var _thumb: HandFinger = $Thumb
@onready var _fingers: Array[HandFinger] = [$Little, $Ring, $Middle, $Index]
@onready var _weeds: Array[HandWeed] = [$Weed1, $Weed2, $Weed3]


func fit(length: float, waterline: float) -> void:
	_long = length - HAND
	(material as ShaderMaterial).set_shader_parameter(&"waterline", waterline)


func pose(elbow: Vector2, reach: float, turn: float, to: float, open: float) -> void:
	_elbow = elbow
	_reach = reach
	_turn = turn
	side = to
	_open = open


func wake() -> void:
	_rests = false
	_clings = 0.0
	set_physics_process(true)


func rest() -> void:
	_rests = true
	_clings = 0.0


## one finger moves in its sleep
func dream(which: int) -> void:
	_fingers[which % _fingers.size()].twitch()
	set_physics_process(true)


## a ring went by that does not wake it
func shiver() -> void:
	if _rests:
		_fold.velocity += 1.4
	for finger in _fingers:
		finger.twitch()
	set_physics_process(true)


## its fingers hold on to what it is about to slide off
func cling() -> void:
	_clings = 1.0


## down on the ground in this very tick
func slam() -> void:
	_was = _turn
	_roll.snap(lies.roll)
	_back.snap(lies.back)
	_bend.snap(0.0)
	_fold.snap(0.0)
	_splay = lies.splay
	_last = lies.flex.z
	for i in _fingers.size():
		_fingers[i].snap(lies.flex.x, lies.flex.y, -3.4 - i * 0.7)
	_thumb.snap(lies.thumb.y, 0.2, -5.0)
	_lay(0.0)


func _physics_process(delta: float) -> void:
	_clock += delta
	_asleep = move_toward(_asleep, 1.0 if _rests else 0.0, delta / (FLOATS if _rests else DIVES))
	_swing(delta)
	_lay(delta)
	if _rests and _asleep == 1.0 and _fold.velocity == 0.0 and _fingers.all(func(finger: HandFinger) -> bool: return finger.is_still()) and _weeds.all(func(weed: HandWeed) -> bool: return weed.is_still()):
		set_physics_process(false)


func _swing(delta: float) -> void:
	var gone := _turn - _was
	_was = _turn
	var rate := side * gone / delta if absf(gone) < 1.0 else 0.0
	var off := side * _turn - FLAT
	var flat := clampf(1.0 - absf(off) / (OFF if off > 0.0 else FROM), 0.0, 1.0)
	var loom := minf(_open, 1.0 - flat)
	var hang := 1.0 - flat - loom
	var sleep := _drowse()
	_fold.step(side * FOLD * clampf(1.0 + _elbow.y / OPENS, 0.0, 1.0) * (1.0 - sleep), delta)
	_roll.step(lerpf(hangs.roll * hang + looms.roll * loom + lies.roll * flat, sleeps.roll, sleep), delta)
	# it comes up behind the arm that carries it
	_back.step(lerpf((hangs.back + acos(clampf(_reach, -1.0, 1.0))) * hang + looms.back * loom + lies.back * flat, sleeps.back, sleep), delta)
	_bend.step(lerpf(hangs.bend * hang + looms.bend * loom + lies.bend * flat - clampf(rate * DRAG.x, -MOST.x, MOST.x), sleeps.bend, sleep), delta)
	_splay = lerpf(_splay, lerpf(hangs.splay * hang + looms.splay * loom + lies.splay * flat, sleeps.splay, sleep), minf(delta * 30.0, 1.0))
	var flex := (hangs.flex * hang + looms.flex * loom + lies.flex * flat).lerp(sleeps.flex, sleep)
	var thumb := (hangs.thumb * hang + looms.thumb * loom + lies.thumb * flat).lerp(sleeps.thumb, sleep)
	if _clings > 0.0:
		flex = flex.lerp(claws.flex, _clings)
		thumb = thumb.lerp(claws.thumb, _clings)
	_last = lerpf(_last, flex.z, minf(delta * 30.0, 1.0))
	var behind := clampf(rate * DRAG.y, -MOST.y, MOST.y)
	for i in _fingers.size():
		# while it lies they feel for something
		var feels := flat * (1.0 - _clings) * maxf(sin(_clock * (2.3 + i * 0.37) + i * 1.9) - 0.72, 0.0)
		_fingers[i].bend(flex.x - behind - feels * 0.5, flex.y + behind * 0.4 + feels * 0.9, delta)
	_thumb.bend(thumb.y - behind, 0.16 + _last * 0.4, delta)
	_spread = thumb.x


func _drowse() -> float:
	return smoothstep(0.0, 1.0, _asleep)


func _lay(delta: float) -> void:
	var sleep := _drowse()
	_upper.transform = Transform2D(side * TILT * minf(-_elbow.y / LONG, 1.0) - _fold.value * 0.5, _elbow)
	_knob.position = _elbow
	var to := Vector2.UP.rotated(lerpf(_turn, side * drowsy, sleep) + _fold.value)
	var down := Vector2(-to.y, to.x) * side
	var reach := lerpf(_reach, 1.0, sleep)
	var seen := reach * _long / FORE
	_fore.transform = Transform2D(down, -to * (seen if absf(seen) > 0.1 else 0.1), _elbow)
	wrist = _elbow + to * _long * reach
	to = to.rotated(side * _bend.value)
	down = Vector2(-to.y, to.x) * side
	var tipped := sin(_back.value)
	along = to * cos(_back.value)
	across = down * sin(_roll.value) + to * cos(_roll.value) * tipped
	inward = down * cos(_roll.value) - to * sin(_roll.value) * tipped
	_plate.transform = Transform2D(across, -along if absf(cos(_back.value)) > 0.2 else -to * 0.2, wrist)
	var palm := Transform2D(along, across, wrist)
	var fan := Vector3(_splay, _last, _spread)
	var moves := not (palm.is_equal_approx(_palm) and fan.is_equal_approx(_fan))
	if moves:
		_palm = palm
		_fan = fan
	for finger in _fingers:
		if moves or not finger.is_still():
			finger.lay(self, _splay * finger.across / HandFinger.EDGE, _last)
	if moves or not _thumb.is_still():
		_thumb.lay(self, _spread, 0.16)
	if delta > 0.0:
		for weed in _weeds:
			weed.hang(_elbow + _fore.transform.y * -weed.spot.y + _fore.transform.x * weed.spot.x, delta)
