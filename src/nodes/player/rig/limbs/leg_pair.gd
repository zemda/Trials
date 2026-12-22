class_name LegPair
extends RefCounted
## on the ground the stepper has the feet, in the air they are weights that swing after the mode's targets

const LENGTH := 9.0 * RigPose.CELL
const FREE_LENGTH := 10.3 * RigPose.CELL
## a foot behind him that the leg pulls this far off the ground steps (px)
const TAUT := 1.0
const LOOSE := 4.0
## the most speed a foot takes along when it leaves the ground (px/s)
const FASTEST := 500.0
const THICK := 5.0 * RigPose.CELL
## facing us the knees also give way to their own side
const KNEE_OUT := 0.35
const KNEE_FORWARD := 1.6
## feet at rest check this often if the ground is still the same (ticks)
const LOOK_AGAIN := 10

var stepper: GaitStepper
var feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var knees := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var grounded := false

var _free: Array[RigSpringVector] = [RigSpringVector.new(), RigSpringVector.new()]
var _hips_were := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
## standing here like this moved nothing last tick, so it will not now
var _at_rest := false
var _waited := 0
var _stand := Vector2.ZERO
var _rests := PackedFloat32Array([0.0, 0.0])


func _init(settings: GaitSettings, probe: TerrainProbe) -> void:
	stepper = GaitStepper.new(settings, probe)


func reset(stand: Vector2, hips: PackedVector2Array, rests: PackedFloat32Array) -> void:
	stepper.plant_all(stand, rests)
	grounded = true
	_at_rest = false
	for side in 2:
		_hips_were[side] = hips[side]
		feet[side] = stepper.feet[side].position
		_free[side].snap(feet[side])


func stands(side: int) -> bool:
	return grounded and stepper.feet[side].stands


func walk(stand: Vector2, rests: PackedFloat32Array, input: MotionInput, delta: float) -> void:
	var same := stand == _stand and rests == _rests
	if same and _at_rest and _waited < LOOK_AGAIN:
		_waited += 1
		return
	_waited = 0
	if not grounded:
		for side in 2:
			stepper.feet[side].position = feet[side]
		stepper.land(stand, rests, input.velocity.x)
		grounded = true
	stepper.step(stand, rests, input, delta)
	_at_rest = same and stepper.stance.settled
	_stand = stand
	for side in 2:
		_rests[side] = rests[side]
		var at := stepper.feet[side].position
		var by := at - feet[side]
		if by != Vector2.ZERO:
			_at_rest = false
		_free[side].snap(at, (by / delta).limit_length(FASTEST))
		feet[side] = at


func swing(intent: RigIntent, hips: PackedVector2Array, ground_y: float, room: RigRoom, delta: float) -> void:
	if grounded:
		stepper.release()
		grounded = false
		_at_rest = false
		for side in 2:
			_free[side].value = feet[side]
	var front := intent.side_of(0)
	var way := Vector2(intent.facing, 1.0)
	for side in 2:
		var hip := hips[side]
		var spring := _free[side]
		spring.frequency = intent.foot_follow
		spring.damping = intent.foot_damping
		var target := hip + intent.foot_targets[0 if side == front else 1] * way
		var foot := spring.step(target, delta, hip - _hips_were[side])
		feet[side] = Vector2(room.fit(foot.x, THICK * 0.5), minf(foot.y, ground_y))


## whatever holds a foot, the leg gets no longer than it is
func bend(hips: PackedVector2Array, yaw: float, floor_y: float) -> void:
	for side in 2:
		var hip := hips[side]
		var foot := hip + (feet[side] - hip).limit_length(stepper.settings.leg_reach)
		stepper.feet[side].taut = foot.distance_to(feet[side]) > TAUT
		feet[side] = foot
		_hips_were[side] = hip
		var loose := clampf(foot.distance_to(hip + Vector2(0.0, LENGTH)) / LOOSE, 0.0, 1.0)
		var sway := clampf(yaw * KNEE_FORWARD + (KNEE_OUT if side == 1 else -KNEE_OUT), -1.0, 1.0)
		var knee := TwoBone.bow(hip, foot, lerpf(LENGTH, FREE_LENGTH, loose), sway)
		knees[side] = Vector2(knee.x, minf(knee.y, floor_y - THICK))
