@abstract
class_name LimpFigure
extends Node2D
## The figure without a will of its own: seven of its joints are points of a VerletBody, the rest of the pose follows them.


enum { HEAD, CHEST, HIPS, HAND_L, HAND_R, FOOT_L, FOOT_R, COUNT }

const FROM_POSE: Array[int] = [RigPose.HEAD, RigPose.CHEST, RigPose.HIPS, RigPose.HAND_L, RigPose.HAND_R, RigPose.FOOT_L,
		RigPose.FOOT_R]
const HALF_HEAD := Vector2(0.0, 8.0) * RigPose.CELL
## wider than tall, so tipped over the head is further from the chest
const HEAD_ASIDE := 7.0 * RigPose.CELL
## it is always drawn upright, the hips at most this far beside the chest and at least this far below
const TORSO := Vector2(3.0, 6.0) * RigPose.CELL
const LEG := 7.5 * RigPose.CELL
const GRAVITY := Vector2(0.0, 900.0)

var _bones: VerletBody
var _before: PackedVector2Array
var _pose := RigPose.new()


func _go_limp(pose: RigPose) -> void:
	_pose.copy_from(pose)
	_pose.eyes_shut = true
	_pose.eyes = Vector2.ZERO
	_pose.gripping.fill(0)
	_pose.planted.fill(0)
	# behind the head
	_pose.arms_up = true
	_bones = VerletBody.new()
	for i in COUNT:
		_bones.add_point(pose.points[FROM_POSE[i]] - (HALF_HEAD if i == HEAD else Vector2.ZERO))
	_bones.link(HEAD, CHEST)
	_bones.link(CHEST, HIPS)
	_bones.link(HEAD, HIPS)
	_bones.link(FOOT_L, FOOT_R)
	for side in 2:
		_bones.tie(CHEST, HAND_L + side, ArmPair.REACH)
		_bones.tie(HIPS, FOOT_L + side, LEG)
	_before = _bones.points.duplicate()


func _remember() -> void:
	for i in COUNT:
		_before[i] = _bones.points[i]


func _follow_bones() -> void:
	var fraction := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	var points := _pose.points
	for i in COUNT:
		points[FROM_POSE[i]] = _before[i].lerp(_bones.points[i], fraction)
	var chest := points[RigPose.CHEST]
	var up := (points[RigPose.HEAD] - chest).normalized()
	points[RigPose.HEAD] += HALF_HEAD + Vector2(up.x * (1.0 + up.y) * HEAD_ASIDE, 0.0)
	var hips := points[RigPose.HIPS]
	points[RigPose.HIPS] = Vector2(clampf(hips.x, chest.x - TORSO.x, chest.x + TORSO.x), maxf(hips.y, chest.y + TORSO.y))
	points[RigPose.ROOT] = points[RigPose.HIPS] - RigSpine.HIPS
	for side in 2:
		var out := Vector2(1.0 if side == 1 else -1.0, 1.0)
		points[RigPose.SHOULDER_L + side] = chest + RigBody.SHOULDER * out
		points[RigPose.HIP_L + side] = points[RigPose.HIPS] + RigBody.HIP * out
		_bend(RigPose.SHOULDER_L + side, RigPose.ELBOW_L + side, RigPose.HAND_L + side, ArmPair.LENGTH, out.x)
		_bend(RigPose.HIP_L + side, RigPose.KNEE_L + side, RigPose.FOOT_L + side, LegPair.LENGTH, out.x)


## outwards, or up when the limb lies on the floor
func _bend(root: int, joint: int, tip: int, length: float, out: float) -> void:
	var points := _pose.points
	var sway := (points[tip] - points[root]).normalized().orthogonal().dot(Vector2(out, -0.6))
	points[joint] = TwoBone.bow(points[root], points[tip], length, clampf(sway, -1.0, 1.0))
