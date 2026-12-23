class_name RigPose
extends RefCounted
## sides are as seen on screen, so turning round never swaps a limb

enum { ROOT, HIPS, CHEST, HEAD, SHOULDER_L, SHOULDER_R, ELBOW_L, ELBOW_R, HAND_L, HAND_R, HIP_L, HIP_R, KNEE_L, KNEE_R,
		FOOT_L, FOOT_R, COUNT }

const PIXEL := 2.1
const CELL := PIXEL * 0.5

var points := PackedVector2Array()
var yaw := 0.5
var eyes := Vector2.ZERO
var eyes_shut := false
var hidden := false
var gripping := PackedByteArray([0, 0])
var planted := PackedByteArray([0, 0])
var arms_up := false
var line_in_hand := false


func _init() -> void:
	points.resize(COUNT)


func copy_from(other: RefCounted) -> void:
	var from := (other as RigPose).points
	for i in COUNT:
		points[i] = from[i]
	yaw = other.yaw
	eyes = other.eyes
	_copy_states(other as RigPose)


func blend(a: RefCounted, b: RefCounted, t: float) -> void:
	var from := (a as RigPose).points
	var to := (b as RigPose).points
	for i in COUNT:
		points[i] = from[i].lerp(to[i], t)
	yaw = lerpf(a.yaw, b.yaw, t)
	eyes = a.eyes.lerp(b.eyes, t)
	_copy_states(b as RigPose)


func carry(by: Vector2) -> void:
	for i in COUNT:
		points[i] += by


func holds() -> bool:
	return gripping[0] + gripping[1] > 0


func _copy_states(other: RigPose) -> void:
	eyes_shut = other.eyes_shut
	hidden = other.hidden
	arms_up = other.arms_up
	line_in_hand = other.line_in_hand
	for side in 2:
		gripping[side] = other.gripping[side]
		planted[side] = other.planted[side]
