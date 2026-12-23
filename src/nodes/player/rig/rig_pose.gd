class_name RigPose
extends RefCounted
## One tick of the figure in world space, enough to draw it. Two of them are blended between ticks.
## sides are as seen on screen, so turning round never swaps a limb

enum { ROOT, HIPS, CHEST, HEAD, SHOULDER_L, SHOULDER_R, ELBOW_L, ELBOW_R, HAND_L, HAND_R, HIP_L, HIP_R, KNEE_L, KNEE_R,
		FOOT_L, FOOT_R, COUNT }

## a pixel of the original sprite in world px, cells are half of it
const PIXEL := 2.1
const CELL := PIXEL * 0.5

## ROOT is where he stands, HIPS and CHEST the ends of the torso, HEAD the chin, FOOT the sole
var points := PackedVector2Array()
## 0 faces us, 1 right, -1 left, half turned when standing
var yaw := 0.5
var eyes := Vector2.ZERO
var eyes_shut := false
var hidden := false
## per side, 1 while the hand holds on to something
var gripping := PackedByteArray([0, 0])
## per side, 1 while the sole is flat on the ground
var planted := PackedByteArray([0, 0])
var arms_up := false
## the line of the hook ends in his fists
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


## what is not a number switches at once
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
