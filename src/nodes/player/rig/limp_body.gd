class_name LimpBody
extends Node2D
## The figure gone limp: its joints become VerletBody points thrown by the killing push, they fall, tumble and fade out.


enum { HEAD, CHEST, HIPS, HAND_L, HAND_R, FOOT_L, FOOT_R, COUNT }

const FROM_POSE: Array[int] = [RigPose.HEAD, RigPose.CHEST, RigPose.HIPS, RigPose.HAND_L, RigPose.HAND_R, RigPose.FOOT_L,
		RigPose.FOOT_R]
const SPIN: Array[float] = [1.2, 1.1, 1.0, 1.3, 1.3, 0.7, 0.7]
## how high over the floor head, chest, hips and hands come to rest
const LYING: Array[float] = [8.0 * RigPose.CELL, 9.0 * RigPose.CELL, 4.0 * RigPose.CELL, ArmPair.FIST, ArmPair.FIST]
const HALF_HEAD := Vector2(0.0, 8.0) * RigPose.CELL
## wider than tall, so tipped over the head is further from the chest
const HEAD_ASIDE := 7.0 * RigPose.CELL
## it is always drawn upright, the hips at most this far beside the chest and at least this far below
const TORSO := Vector2(3.0, 6.0) * RigPose.CELL
const LEG := 7.5 * RigPose.CELL
## he tips over the way he was pushed, or forward if that was hardly sideways (px/s)
const TOPPLE := 25.0
const SIDEWAYS := 40.0
const GRAVITY := Vector2(0.0, 900.0)
const SOLID := 0.25

var _bones := VerletBody.new()
var _probe: TerrainProbe
var _before := PackedVector2Array()
var _pose := RigPose.new()
var _figure := RigSnapshot.new()
var _age := 0.0
var _life := 1.0


## Fades out over life seconds, then is gone.
func start(pose: RigPose, push: Vector2, life: float) -> void:
	_life = life
	_pose.copy_from(pose)
	_pose.eyes_shut = true
	_pose.eyes = Vector2.ZERO
	_pose.gripping.fill(0)
	_pose.planted.fill(0)
	# behind the head
	_pose.arms_up = true
	var delta := 1.0 / Engine.physics_ticks_per_second
	for i in COUNT:
		_bones.add_point(pose.points[FROM_POSE[i]] - (HALF_HEAD if i == HEAD else Vector2.ZERO))
		_bones.push(i, push * SPIN[i], delta)
	_bones.push(HEAD, Vector2(TOPPLE * signf(push.x if absf(push.x) > SIDEWAYS else pose.yaw), 0.0), delta)
	_bones.link(HEAD, CHEST)
	_bones.link(CHEST, HIPS)
	_bones.link(HEAD, HIPS)
	_bones.link(FOOT_L, FOOT_R)
	for side in 2:
		_bones.tie(CHEST, HAND_L + side, ArmPair.REACH)
		_bones.tie(HIPS, FOOT_L + side, LEG)
	_bones.keep = 0.99
	_bones.iterations = 6
	_bones.friction = 0.3
	_before = _bones.points.duplicate()


func _ready() -> void:
	_probe = TerrainProbe.new(get_world_2d())
	_figure.z_index = RigView.Z
	add_child(_figure)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	for i in COUNT:
		_before[i] = _bones.points[i]
	_bones.step(GRAVITY, delta)
	_bones.collide(_probe)
	for i in LYING.size():
		_bones.hold_up(i, LYING[i], _probe)
	_keep_head_out()


func _keep_head_out() -> void:
	for side in 2:
		var reach := RigSpine.HALF_HEAD if side == 1 else -RigSpine.HALF_HEAD
		var wall := _probe.wall_at(_bones.points[HEAD], reach)
		if is_finite(wall):
			_bones.points[HEAD].x = wall - reach


func _process(_delta: float) -> void:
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
	_figure.set_pose(_pose)
	_figure.self_modulate.a = clampf((_life - _age) / (_life * (1.0 - SOLID)), 0.0, 1.0)


## outwards, or up when the limb lies on the floor
func _bend(root: int, joint: int, tip: int, length: float, out: float) -> void:
	var points := _pose.points
	var sway := (points[tip] - points[root]).normalized().orthogonal().dot(Vector2(out, -0.6))
	points[joint] = TwoBone.bow(points[root], points[tip], length, clampf(sway, -1.0, 1.0))
