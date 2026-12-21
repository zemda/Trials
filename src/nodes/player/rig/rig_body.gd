class_name RigBody
extends RefCounted
## The figure as springs and limbs on its own pixel grid. Rest places are cells of the old idle frame, so standing
## still it is that frame. Stepped once per physics tick from the mode's intent, it writes the pose to draw.


const PIXEL := RigPose.PIXEL
## From the body's origin down to the floor it stands on.
const FLOOR := Vector2(0.0, 3.0)
const HEAD_CELL := Vector2(-6, -16)
const TORSO_CELL := Vector2(-5, -8)
const SHOULDER_CELLS: Array[Vector2] = [Vector2(4, -6), Vector2(-5, -6)]
const HIP_CELLS: Array[Vector2] = [Vector2(1, -3), Vector2(-2, -3)]
const HAND_REST := Vector2(0.0, 3.0 * PIXEL)
## How far a free hand swings from its shoulder.
const ARM_SWING_REACH := 8.0
const MAX_DROP := 2.2 * PIXEL
const MAX_RISE := PIXEL
const HEAD_LAG := 0.001
const HEAD_LAG_MAX := PIXEL
const GROUND_SEARCH := 64.0
const SLOPE_FLAT := 0.999
## half the player's width, how far out the corner it rests on a slope with is
const HALF_WIDTH := 7.0
const BLINK_EVERY := 211
const BLINK_TICKS := 6

var style: LegStyle
var legs: LegPair
var arms: ArmPair
var pose := RigPose.new()
var facing := 1.0
## Distance from the hips down to the ground, INF when there is none in reach.
var ground_distance := INF
var shoulders := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var hips := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])

var _probe: TerrainProbe
var _shift := RigSpringVector.new(10.0, 0.9)
var _bob := RigSpring.new(8.0, 0.65)
var _squash := RigSpring.new(6.0, 0.35)
var _lean := RigSpring.new(5.0, 0.6)
## on a slope the body rests on its uphill corner, the figure sinks onto the ground under its middle
var _slope := RigSpring.new(15.0, 1.0)
var _head := RigSpringVector.new(7.0, 0.45)
var _eyes := RigSpringVector.new(8.0, 0.8)
var _grid := Vector2.ZERO
var _last_root := Vector2.ZERO


func _init(leg_style: LegStyle, probe: TerrainProbe) -> void:
	_probe = probe
	style = leg_style
	pose.legs = style
	legs = LegPair.new(style.gait, probe)
	arms = ArmPair.new(ARM_SWING_REACH)


func reset(at: Vector2, facing_now: float) -> void:
	facing = facing_now
	_last_root = at
	_grid = at + FLOOR
	for spring in [_bob, _squash, _lean, _slope]:
		spring.snap(0.0)
	_shift.snap(Vector2.ZERO)
	_head.snap(Vector2.ZERO)
	_eyes.snap(Vector2.ZERO)
	_place()
	legs.reset(hips, facing)
	arms.reset(shoulders, HAND_REST)


## Landing at fall_speed px/s: the body drops onto the feet and the head sinks into it.
func land(fall_speed: float) -> void:
	var hit := clampf(fall_speed / 600.0, 0.0, 1.0)
	_bob.kick(30.0 + 90.0 * hit)
	_squash.kick(15.0 + 25.0 * hit)


func take_off(rise_speed: float) -> void:
	_bob.kick(-clampf(rise_speed / 400.0, 0.0, 1.0) * 30.0)


func step(intent: RigIntent, input: MotionInput, delta: float) -> void:
	facing = intent.facing
	var root := input.position
	var carried := root - _last_root
	_last_root = root
	_grid = root + FLOOR + _shift.step(intent.shift, delta)
	_bob.step(intent.crouch, delta)
	_squash.step(0.0, delta)
	_lean.step(intent.lean, delta)
	_head.step((-input.acceleration * HEAD_LAG).limit_length(HEAD_LAG_MAX), delta)
	var slope := _ground()
	_slope.step(slope if intent.feet == RigIntent.Feet.GROUND else 0.0, delta)
	_place()
	legs.update(intent, hips, input.velocity, _ground_y(), delta)
	arms.update(intent, shoulders, carried, delta)
	_write_pose(intent, input, delta)


## Where a cell's centre sits in the world this tick, mirrored by facing.
func at_cell(cell: Vector2) -> Vector2:
	return _grid + Vector2((cell.x + 0.5) * facing, cell.y + 0.5) * PIXEL


## Where foot i stands from its hip in facing space, on the floor under a figure at rest.
func standing_foot(i: int) -> Vector2:
	return Vector2(style.gait.stance[i], -(HIP_CELLS[i].y + 0.5) * PIXEL)


## How far the ground lies below hip i, as of the last tick.
func drop_below(i: int) -> float:
	return _ground_y() - hips[i].y


## Finds the ground under the body, returns how far a slope there lies below the floor the body stands on.
func _ground() -> float:
	var mid := (hips[0] + hips[1]) * 0.5 if hips[0] != Vector2.ZERO else _grid
	var from := Vector2(mid.x, minf(mid.y, at_cell(HIP_CELLS[0]).y))
	var hit := _probe.cast(from, from + Vector2(0.0, GROUND_SEARCH))
	ground_distance = hit.point.y - mid.y if hit != null else INF
	if hit == null or hit.normal.y < -SLOPE_FLAT or hit.normal.y > -0.5:
		return 0.0
	var gap := hit.point.y - _grid.y
	var resting := HALF_WIDTH * absf(hit.normal.x / hit.normal.y) + PIXEL
	return gap if gap > 0.0 and gap <= resting else 0.0


func _ground_y() -> float:
	return (hips[0].y + hips[1].y) * 0.5 + ground_distance


func _place() -> void:
	var drop := clampf(_bob.value, -MAX_RISE, MAX_DROP) + _slope.value
	var body := Vector2(_lean.value * 0.35 * facing, drop)
	var head := Vector2(_lean.value * facing, drop + clampf(_squash.value, 0.0, PIXEL)) + _head.value
	pose.points[RigPose.GRID] = _grid
	pose.points[RigPose.HEAD] = at_cell(HEAD_CELL) + head
	pose.points[RigPose.TORSO] = at_cell(TORSO_CELL) + body
	for i in 2:
		hips[i] = at_cell(HIP_CELLS[i]) + body
		shoulders[i] = at_cell(SHOULDER_CELLS[i]) + body


func _write_pose(intent: RigIntent, input: MotionInput, delta: float) -> void:
	for i in 2:
		pose.points[RigPose.SHOULDER_NEAR + i] = shoulders[i]
		pose.points[RigPose.HAND_NEAR + i] = arms.hands[i]
		pose.points[RigPose.HIP_NEAR + i] = hips[i]
		pose.points[RigPose.FOOT_NEAR + i] = legs.feet[i]
		pose.gripping[i] = intent.gripping[i]
	pose.arm_shapes = intent.arm_shapes
	var look := intent.look - pose.points[RigPose.HEAD]
	var eye_target := Vector2.ZERO
	if look.length() > 8.0:
		var unit := look.normalized()
		eye_target = Vector2(unit.x * facing, unit.y)
	pose.eyes = _eyes.step(eye_target, delta)
	var blink_at := posmod(input.tick, BLINK_EVERY)
	pose.blink = blink_at < BLINK_TICKS and blink_at > 1
	pose.facing = facing
	pose.hidden = intent.hidden
	pose.turned = intent.turned
