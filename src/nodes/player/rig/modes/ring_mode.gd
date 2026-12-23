class_name RingMode
extends RigMode
## hangs from what the hook bit, right under it on long arms or beside it when his body is up there

@export_range(0.0, 1.5) var max_tilt := 0.6
## how far he may get from his body, at rest a little less (px)
@export var leash := 17.0
@export_group("Hold", "hold_")
## his soles from the ring, x away from where he faces (px)
@export var hold_long := Vector2(0.0, 38.0)
@export var hold_beside := Vector2(7.5, 15.5)
## how far he leans back from a ring beside him (rad)
@export var hold_lean := 0.42
@export_group("Fists", "fists_")
## how far they get from the middle of the shoulders (px)
@export var fists_up := 26.0
@export var fists_side := 14.0
@export var fists_down := 9.5
@export var fists_apart := 4.2
@export_group("")
## cells from the hips
@export var legs: Array[Vector2] = [Vector2(-0.9, 9.4), Vector2(0.9, 9.0)]

## he takes hold of a ring this near to his chest and lets go of it this far away (px)
const TAKES := 24.0
const LEAVES := 85.0
## a corner of the line will do as well with the hook at most this far behind it (px)
const BEHIND := 48.0
## and still does while the line runs past it this near (px)
const PASSES := 8.0
## where the ring has to be over his soles for long arms (px)
const LOW := 10.0
const HIGH := 24.0
## how fast he gives in to where his body mostly is (1/s)
const SETTLES := 1.6
## a pendulum about the fists (px)
const SWING := 23.0
const NEAR := 22.0
const FAR := 44.0
## up to here he gets away from his body freely, from there on it takes him along (px)
const SLACK := 9.0
const CALM := 7.0
const CALM_TIME := 0.15

var _weight := RigSpringVector.new(2.4, 0.4)
var _pull := RigSpringVector.new(5.0, 1.0)
## what his hands go for, the hook's bite or the corner its line leads round just before
var _ring := Vector2.ZERO
var _ring_speed := Vector2.ZERO
## that corner from the bite
var _corner := Vector2.ZERO
var _height := 0.0
var _facing := 1.0
var _calm := 0.0


static func is_near(input: MotionInput, holds: bool) -> bool:
	var first := input.hook_from.distance_to(input.hook_to)
	return first < (LEAVES if holds else TAKES) and HookLinePath.length_of(input.line) - first < BEHIND


func _enter() -> void:
	var input: MotionInput = host.input
	var body: RigBody = host.body
	_corner = Vector2.ZERO
	_ring = _find_hold(input)
	_ring_speed = Vector2.ZERO
	_facing = body.facing
	_height = input.position.y - _ring.y
	_weight.snap(input.position - _ring + body.shift - input.velocity * get_physics_process_delta_time(), input.velocity)
	_pull.snap(input.acceleration.limit_length(LineMode.HARDEST_PULL))
	_calm = 0.0
	body.arms.regrip()


func _exit() -> void:
	(host.body as RigBody).arms.regrip()


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_follow(input, body, delta)
	if input.wall != 0.0:
		_facing = input.wall
	var below := input.position - _ring
	_height = lerpf(_height, below.y, 1.0 - exp(-SETTLES * delta))
	var beside := 1.0 - smoothstep(LOW, HIGH, _height)
	var hold := hold_long.lerp(hold_beside, beside) * Vector2(-_facing, 1.0)
	var shift := _taken_along(_weight.step(_kept_near(below, hold, input, body), delta) - below)
	var at := below + shift
	intent.placed = true
	intent.shift = shift
	intent.facing = _facing
	intent.stretched = true
	var lean := -_facing * hold_lean * beside
	_lean(intent, input, at - Vector2(hold.x, 0.0), lean, delta)
	_hang_legs(intent, intent.tilt - lean)
	_take_hold(intent, body)
	_calm = _calm + delta if _weight.velocity.length() < CALM else 0.0
	intent.resting = _calm > CALM_TIME


func _follow(input: MotionInput, body: RigBody, delta: float) -> void:
	var corner := _corner
	var ring := _find_hold(input)
	var by := ring - _ring
	_ring = ring
	# he stays and only his hands go over
	if corner.distance_squared_to(_corner) > 1.0:
		_weight.value -= by
		_height -= by.y
		body.arms.regrip()
		return
	_weight.velocity -= by / delta - _ring_speed
	_ring_speed = by / delta


func _find_hold(input: MotionInput) -> Vector2:
	var bite := input.line_end()
	if input.line.size() > 2:
		_corner = input.hook_to - bite
	elif _corner != Vector2.ZERO:
		var past := Geometry2D.get_closest_point_to_segment(bite + _corner, input.hook_from, bite)
		if past.distance_to(bite + _corner) > PASSES:
			_corner = Vector2.ZERO
	return bite + _corner


func _kept_near(below: Vector2, hold: Vector2, input: MotionInput, body: RigBody) -> Vector2:
	var place := below + (hold - below).limit_length(leash)
	place.x = body.room.fit(_ring.x + place.x, RigSpine.HALF_HEAD) - _ring.x
	# his head is wider than his body, which touches this wall
	var beside := below.x - input.wall * (RigSpine.HALF_HEAD - RigBody.HALF_WIDTH)
	if input.wall != 0.0 and (place.x - beside) * input.wall > 0.0:
		place.x = beside
	return place


func _taken_along(shift: Vector2) -> Vector2:
	var far := shift.length()
	if far <= SLACK:
		return shift
	var give := leash - SLACK
	return shift * ((SLACK + give * (1.0 - exp((SLACK - far) / give))) / far)


func _lean(intent: RigIntent, input: MotionInput, at: Vector2, lean: float, delta: float) -> void:
	var pull := _pull.step(input.acceleration.limit_length(LineMode.HARDEST_PULL), delta)
	var flung := atan2(pull.x, maxf(RigBody.GRAVITY - pull.y, LineMode.LIGHT))
	var hung := lean - at.x / SWING * smoothstep(-4.0, 10.0, at.y)
	intent.tilt = clampf(lerpf(hung, flung, smoothstep(NEAR, FAR, at.length())), -max_tilt, max_tilt)


func _hang_legs(intent: RigIntent, swing: float) -> void:
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 2.6
	intent.foot_damping = 0.35
	for i in 2:
		intent.foot_targets[i] = legs[i].rotated(swing * _facing) * RigPose.CELL


func _take_hold(intent: RigIntent, body: RigBody) -> void:
	var chest := (body.shoulder(intent, 0) + body.shoulder(intent, 1)) * 0.5
	var way := chest.direction_to(_ring)
	var reach := lerpf(fists_side, fists_down if way.y > 0.0 else fists_up, way.y * way.y)
	var fist := chest + way * minf(reach, chest.distance_to(_ring))
	# one behind the other on a line to the side, next to each other under a ring
	var apart := Vector2(1.0, way.y * clampf(way.x * 3.0, -1.0, 1.0)) * fists_apart * 0.5
	for i in 2:
		intent.hands[i] = fist + (apart if intent.side_of(i) == 1 else -apart)
		intent.gripping[i] = 1
	intent.arms_up = fist.y < chest.y - 6.0
	intent.line_in_hand = true
