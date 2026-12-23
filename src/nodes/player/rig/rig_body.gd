class_name RigBody
extends RefCounted
## all rest places are those of the old idle frame, so standing still he looks just like it

const PIXEL := RigPose.PIXEL
const FLOOR := Vector2(0.0, 3.0)
## limb roots on the right, from the chest and from the hips
const SHOULDER := Vector2(6.0, 2.0) * RigPose.CELL
const HIP := Vector2(3.5, -3.0) * RigPose.CELL
const GRAVITY := 980.0
const GROUND_SEARCH := 64.0
const GROUND_SEARCH_FROM := Vector2(0.0, -9.0) * RigPose.CELL
const SLOPE_FLAT := 0.999
## half the hitbox, a corner of it rests on a slope
const HALF_WIDTH := 7.0
## from standing to a run or back (1/s)
const RUN_RATE := 10.0
## how he gets back to where his body is, and how gently after a hold he let go of (Hz)
const SHIFT_HZ := 6.0
const LET_DOWN_HZ := 2.0
const THERE := 0.5

var spine: RigSpine
var legs: LegPair
var arms := ArmPair.new()
var habits: RigHabits
var room: RigRoom
var pose := RigPose.new()
var facing := 1.0
var root := Vector2.ZERO
## INF when there is none in reach (px)
var ground_distance := INF
## a tick ago, the landing has already taken it from the input (px/s)
var fall_speed := 0.0
## how far he is from where his body is (px)
var shift: Vector2:
	get:
		return _shift.value

var _probe: TerrainProbe
var _shift := RigSpringVector.new(SHIFT_HZ, 0.9)
## on a slope the body rests on its uphill corner, the figure sinks onto the ground under its middle
var _slope := RigSpring.new(15.0, 1.0)
var _slope_below := 0.0
var _looked_from := Vector2.INF
var _yaw: RigSpring
var _eyes: RigSpringVector
var _eyes_reach := Vector2.ZERO
var _shoulders := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _hips := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _rests := PackedFloat32Array([0.0, 0.0])
var _running := 0.0
var _arms_up := false


func _init(settings: SpineSettings, gait: GaitSettings, habit_settings: HabitSettings, probe: TerrainProbe) -> void:
	_probe = probe
	_yaw = RigSpring.new(settings.turn_hz, settings.turn_damping)
	_eyes = RigSpringVector.new(settings.eyes_hz, settings.eyes_damping)
	_eyes_reach = settings.eyes_reach
	spine = RigSpine.new(settings)
	habits = RigHabits.new(habit_settings)
	legs = LegPair.new(gait, probe)
	room = RigRoom.new(probe)


func reset(at: Vector2, facing_now: float) -> void:
	facing = facing_now
	fall_speed = 0.0
	_arms_up = false
	root = at
	_looked_from = Vector2.INF
	_slope.snap(0.0)
	_yaw.snap(facing * 0.5)
	_shift.snap(Vector2.ZERO)
	_eyes.snap(Vector2.ZERO)
	_running = 0.0
	room.reset()
	spine.reset(at + FLOOR)
	_join_limbs()
	legs.reset(at + FLOOR, _hips, _rests)
	arms.reset(_shoulders)


func carry(to: Vector2) -> Vector2:
	var by := to - root
	root = to
	if by != Vector2.ZERO:
		spine.carry(by)
		_join_limbs()
	return by


func step(intent: RigIntent, input: MotionInput, carried: Vector2, delta: float) -> void:
	facing = intent.facing
	fall_speed = input.velocity.y
	var on_ground := intent.feet == RigIntent.Feet.GROUND
	var stepper := legs.stepper
	var stand := input.position + FLOOR
	room.look(stand, delta, input.wall_face)
	if intent.placed:
		carried += _place(intent.shift, delta)
	else:
		_come_back(intent.shift + Vector2(room.aside(input.position.x), 0.0), delta)
	stand += _shift.value
	if stand != _looked_from:
		_look_down(stand)
	var floor_at := stand + Vector2(0.0, _slope.step(_slope_below if on_ground else 0.0, delta))
	_yaw.step(facing * intent.turn, delta)
	if on_ground:
		_rests[intent.side_of(1)] -= facing * intent.stance
		legs.walk(floor_at, _rests, input, delta)
	_running = move_toward(_running, stepper.pace if on_ground else 0.0, RUN_RATE * delta)
	habits.step(on_ground and stepper.standing or intent.resting, stepper.pace, input.tick, delta)
	if input.acceleration.y > 0.0:
		spine.fall(minf(input.acceleration.y, GRAVITY) * delta)
	spine.step(floor_at, carried, intent, habits, stepper.sink() if stepper.walking else 0.0, delta)
	if not room.open:
		spine.keep_in(room)
	_join_limbs()
	var lowest := INF
	if on_ground:
		lowest = floor_at.y
		for side in 2:
			_hips[side].y = minf(_hips[side].y, lowest - LegPair.THICK)
	else:
		legs.swing(intent, _hips, stand.y + ground_distance, room, delta)
	legs.bend(_hips, _yaw.value, lowest)
	arms.update(intent, _shoulders, lowest, room, delta)
	_write_pose(intent, stand, delta)


func shoulder(intent: RigIntent, limb: int) -> Vector2:
	return _shoulders[intent.side_of(limb)]


func hip(intent: RigIntent, limb: int) -> Vector2:
	return _hips[intent.side_of(limb)]


func _place(at: Vector2, delta: float) -> Vector2:
	var by := at - _shift.value
	_shift.snap(at, by / delta)
	_shift.frequency = LET_DOWN_HZ
	spine.carry(by)
	return by


func _come_back(to: Vector2, delta: float) -> void:
	if _shift.frequency != SHIFT_HZ and _shift.value.distance_to(to) < THERE:
		_shift.frequency = SHIFT_HZ
	_shift.step(to, delta)


func _look_down(stand: Vector2) -> void:
	_looked_from = stand
	_slope_below = 0.0
	var from := stand + GROUND_SEARCH_FROM
	var hit := _probe.cast(from, from + Vector2(0.0, GROUND_SEARCH))
	ground_distance = hit.point.y - stand.y if hit != null else INF
	if hit == null or hit.normal.y < -SLOPE_FLAT or hit.normal.y > -0.5:
		return
	var resting := HALF_WIDTH * absf(hit.normal.x / hit.normal.y) + PIXEL
	if ground_distance > 0.0 and ground_distance <= resting:
		_slope_below = ground_distance


func _join_limbs() -> void:
	var turned := clampf(_yaw.value, -0.5, 0.5) * RigPose.CELL
	var chest := spine.chest
	var hips := spine.hips
	_shoulders[0] = chest + Vector2(-SHOULDER.x, SHOULDER.y)
	_shoulders[1] = chest + SHOULDER
	var aside := HIP.x * lerpf(1.0, legs.stepper.settings.hips_run, _running)
	_hips[0] = hips + Vector2(turned - aside, HIP.y)
	_hips[1] = hips + Vector2(turned + aside, HIP.y)
	_rests[0] = turned - HIP.x
	_rests[1] = turned + HIP.x


func _write_pose(intent: RigIntent, stand: Vector2, delta: float) -> void:
	var points := pose.points
	var gripping := pose.gripping
	var planted := pose.planted
	var hands := arms.hands
	var elbows := arms.elbows
	var knees := legs.knees
	var feet := legs.feet
	points[RigPose.ROOT] = stand
	points[RigPose.HIPS] = spine.hips
	points[RigPose.CHEST] = spine.chest
	points[RigPose.HEAD] = spine.head
	for side in 2:
		points[RigPose.SHOULDER_L + side] = _shoulders[side]
		points[RigPose.ELBOW_L + side] = elbows[side]
		points[RigPose.HAND_L + side] = hands[side]
		points[RigPose.HIP_L + side] = _hips[side]
		points[RigPose.KNEE_L + side] = knees[side]
		points[RigPose.FOOT_L + side] = feet[side]
		gripping[side] = arms.gripping[side]
		planted[side] = int(legs.stands(side))
	_arms_up = intent.arms_up or (_arms_up and minf(hands[0].y, hands[1].y) < spine.head.y)
	pose.arms_up = _arms_up
	pose.line_in_hand = intent.line_in_hand
	pose.yaw = _yaw.value
	pose.eyes = _eyes.step(_look(intent), delta)
	pose.eyes_shut = intent.eyes_shut or habits.eyes_shut
	pose.hidden = intent.hidden


func _look(intent: RigIntent) -> Vector2:
	var ahead := Vector2(facing, 0.0)
	var way := intent.look - spine.head
	var unit := way.normalized() if way.length_squared() > 64.0 else ahead
	return (unit - ahead) * _eyes_reach + Vector2(habits.glance * facing * 2.0, 0.0)
