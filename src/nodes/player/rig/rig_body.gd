extends RefCounted
## The figure as springs and limbs on its own pixel grid. Rest places are cells of the old idle frame, so standing
## still it is that frame. Stepped once per physics tick from the mode's intent, it writes the pose to draw.

const Damped := preload("res://core/rig/spring.gd")
const Damped2 := preload("res://core/rig/spring2.gd")
const Probe := preload("res://core/rig/terrain_probe.gd")
const Settings := preload("res://core/rig/gait_settings.gd")
const Legs := preload("res://core/rig/leg_pair.gd")
const Arms := preload("res://core/rig/arm_pair.gd")
const Intent := preload("res://core/rig/rig_intent.gd")
const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const MotionInput := preload("res://nodes/player/rig/motion_input.gd")

const PIXEL := Pose.PIXEL
## From the body's origin down to the floor it stands on.
const FLOOR := Vector2(0.0, 3.0)
const HEAD_CELL := Vector2(-6, -16)
const TORSO_CELL := Vector2(-5, -8)
const SHOULDER_CELLS: Array[Vector2] = [Vector2(4, -6), Vector2(-5, -6)]
const HIP_CELLS: Array[Vector2] = [Vector2(1, -3), Vector2(-2, -3)]
const HAND_REST := Vector2(0.0, 3.0 * PIXEL)
## Hands up beside the head, hanging from a rope or the hook line.
const HANG_CELLS: Array[Vector2] = [Vector2(6, -11), Vector2(-7, -11)]
## How far a hand swings from its shoulder, and how far it reaches to grip something.
const ARM_SWING_REACH := 8.0
const ARM_GRIP_REACH := 13.0
const MAX_DROP := 2.2 * PIXEL
const HEAD_LAG := 0.001
const HEAD_LAG_MAX := PIXEL
const GROUND_SEARCH := 64.0
const BLINK_EVERY := 211
const BLINK_TICKS := 6

var legs: Legs
var arms: Arms
var pose := Pose.new()
var facing := 1.0
## Distance from the hips down to the ground, INF when there is none in reach.
var ground_distance := INF
var shoulders := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var hips := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])

var _probe: Probe
var _bob := Damped.new(8.0, 0.65)
var _squash := Damped.new(6.0, 0.35)
var _lean := Damped.new(5.0, 0.6)
var _head := Damped2.new(7.0, 0.45)
var _eyes := Damped2.new(8.0, 0.8)
var _grid := Vector2.ZERO
var _last_root := Vector2.ZERO


func _init(settings: Settings, probe: Probe) -> void:
	_probe = probe
	legs = Legs.new(settings, probe)
	arms = Arms.new(ARM_SWING_REACH, ARM_GRIP_REACH)


func reset(at: Vector2, facing_now: float) -> void:
	facing = facing_now
	_last_root = at
	_grid = at + FLOOR
	for spring in [_bob, _squash, _lean]:
		spring.snap(0.0)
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


func kick_hand(i: int, impulse: Vector2) -> void:
	arms.kick(i, impulse)


func step(intent: Intent, input: MotionInput, delta: float) -> void:
	facing = intent.facing
	var root := input.position
	var carried := root - _last_root
	_last_root = root
	_grid = root + FLOOR
	_bob.step(intent.crouch, delta)
	_squash.step(0.0, delta)
	_lean.step(intent.lean, delta)
	_head.step((-input.acceleration * HEAD_LAG).limit_length(HEAD_LAG_MAX), delta)
	_ground()
	_place()
	legs.update(intent, hips, input.velocity, _ground_y(), delta)
	arms.update(intent, shoulders, carried, delta)
	if legs.touched_down() > 0 and absf(input.velocity.x) > 60.0:
		_bob.kick(absf(input.velocity.x) * 0.06)
	_write_pose(intent, input, delta)


## Where a cell's centre sits in the world this tick, mirrored by facing.
func at_cell(cell: Vector2) -> Vector2:
	return _grid + Vector2((cell.x + 0.5) * facing, cell.y + 0.5) * PIXEL


## How far the ground lies below hip i, as of the last tick.
func drop_below(i: int) -> float:
	return _ground_y() - hips[i].y


func _ground() -> void:
	var from := (hips[0] + hips[1]) * 0.5 if hips[0] != Vector2.ZERO else _grid
	var hit := _probe.cast(from, from + Vector2(0.0, GROUND_SEARCH))
	ground_distance = hit.point.y - from.y if hit != null else INF


func _ground_y() -> float:
	return (hips[0].y + hips[1].y) * 0.5 + ground_distance


func _place() -> void:
	var drop := clampf(_bob.value, 0.0, MAX_DROP)
	var body := Vector2(_lean.value * 0.35 * facing, drop)
	var head := Vector2(_lean.value * facing, drop + clampf(_squash.value, 0.0, PIXEL)) + _head.value
	pose.points[Pose.GRID] = _grid
	pose.points[Pose.HEAD] = at_cell(HEAD_CELL) + head
	pose.points[Pose.TORSO] = at_cell(TORSO_CELL) + body
	for i in 2:
		hips[i] = at_cell(HIP_CELLS[i]) + body
		shoulders[i] = at_cell(SHOULDER_CELLS[i]) + body


func _write_pose(intent: Intent, input: MotionInput, delta: float) -> void:
	for i in 2:
		pose.points[Pose.SHOULDER_NEAR + i] = shoulders[i]
		pose.points[Pose.HAND_NEAR + i] = arms.hands[i]
		pose.points[Pose.HIP_NEAR + i] = hips[i]
		pose.points[Pose.FOOT_NEAR + i] = legs.feet[i]
	var look := intent.look - pose.points[Pose.HEAD]
	var eye_target := Vector2.ZERO
	if look.length() > 8.0:
		var unit := look.normalized()
		eye_target = Vector2(unit.x * facing, unit.y)
	pose.eyes = _eyes.step(eye_target, delta)
	var blink_at := posmod(input.tick, BLINK_EVERY)
	pose.blink = blink_at < BLINK_TICKS and blink_at > 1
	pose.facing = facing
	pose.hidden = intent.hidden
