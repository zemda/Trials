extends RefCounted
## Draws a pose on the figure's pixel grid: sprites on whole cells, limbs as pixel lines between cells.
## Shared by the live figure and the limp body.

const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const Grid := preload("res://core/rig/pixel_grid.gd")
const HEAD := preload("res://assets/sprites/player/rig/rig_head.svg")
const EYE := preload("res://assets/sprites/player/rig/rig_eye.svg")
const EYE_SHUT := preload("res://assets/sprites/player/rig/rig_eye_shut.svg")
const TORSO := preload("res://assets/sprites/player/rig/rig_torso.svg")
const FOOT := preload("res://assets/sprites/player/rig/rig_foot.svg")

const EYES: Array[Vector2i] = [Vector2i(4, 4), Vector2i(8, 4)]
const EYE_ROOM := Vector2i(2, 8)
const FOOT_AT := Vector2i(-2, -1)
const TORSO_SIZE := Vector2i(10, 5)
const LEGS_APART := 3
const ANKLE := Vector2i(0, -2)
const Bone := preload("res://core/rig/two_bone.gd")
## segment lengths in cells, knees bend forward and elbows back and down
const THIGH := 2.6
const SHIN := 2.6
const UPPER_ARM := 2.2
const FOREARM := 2.2
const KNEE_BEND := Vector2(1.0, -0.2)
const ELBOW_BEND := Vector2(-1.0, 1.0)


## With world_grid the figure's cells line up with a fixed grid in the world instead of following the body,
## so a planted foot keeps its pixel while the body moves over it.
static func paint(canvas: CanvasItem, pose: Pose, alpha := 1.0, world_grid := false) -> void:
	if pose.hidden:
		return
	var white := Color(1.0, 1.0, 1.0, alpha)
	var black := Color(0.0, 0.0, 0.0, alpha)
	var p := pose.points
	var origin := p[Pose.GRID]
	if world_grid:
		origin.x = floorf(origin.x / Pose.PIXEL) * Pose.PIXEL
	Grid.begin(canvas, origin, pose.facing, Pose.PIXEL)
	var torso := _cell(pose, origin, p[Pose.TORSO])
	var feet := _feet(pose, origin, torso)
	for i in [1, 0]:
		var foot := feet[i]
		var hip := _cell(pose, origin, p[Pose.HIP_NEAR + i])
		if hip.y <= foot.y + ANKLE.y:
			var joints := _joints(hip, foot + ANKLE, THIGH, SHIN, KNEE_BEND)
			Grid.limb(canvas, joints, 2, white, black)
	_arms(canvas, pose, origin, Color.TRANSPARENT, black)
	Grid.sprite(canvas, TORSO, torso, white)
	for i in [1, 0]:
		Grid.sprite(canvas, FOOT, feet[i] + FOOT_AT, white)
	_arms(canvas, pose, origin, white, Color.TRANSPARENT)
	var head := _cell(pose, origin, p[Pose.HEAD])
	Grid.sprite(canvas, HEAD, head, white)
	var look := Vector2i(roundi(pose.eyes.x), roundi(pose.eyes.y))
	for eye in EYES:
		var at := head + Vector2i(clampi(eye.x + look.x, EYE_ROOM.x, EYE_ROOM.y), eye.y + look.y)
		if pose.blink:
			Grid.sprite(canvas, EYE_SHUT, at + Vector2i(0, 1), white)
		else:
			Grid.sprite(canvas, EYE, at, white)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _cell(pose: Pose, origin: Vector2, point: Vector2) -> Vector2i:
	return Grid.cell(point, origin, pose.facing, Pose.PIXEL)


## Two feet closer than LEGS_APART cells would draw as one stick, so the far one steps aside.
static func _feet(pose: Pose, origin: Vector2, torso: Vector2i) -> Array[Vector2i]:
	var feet: Array[Vector2i] = []
	for i in 2:
		feet.append(_cell(pose, origin, pose.points[Pose.FOOT_NEAR + i] - Vector2(0.0, Pose.PIXEL * 0.5)))
	var gap := feet[0].x - feet[1].x
	if absi(gap) < LEGS_APART:
		feet[1].x = feet[0].x - LEGS_APART * (1 if gap >= 0 else -1)
	for i in 2:
		if feet[i].x + 1 >= torso.x and feet[i].x - 2 < torso.x + TORSO_SIZE.x:
			feet[i].y = maxi(feet[i].y, torso.y + TORSO_SIZE.y)
	return feet


static func _arms(canvas: CanvasItem, pose: Pose, origin: Vector2, white: Color, black: Color) -> void:
	for i in [1, 0]:
		var shoulder := _cell(pose, origin, pose.points[Pose.SHOULDER_NEAR + i])
		var hand := _cell(pose, origin, pose.points[Pose.HAND_NEAR + i])
		Grid.limb(canvas, _joints(shoulder, hand, UPPER_ARM, FOREARM, ELBOW_BEND), 1, white, black)



static func _joints(root: Vector2i, tip: Vector2i, upper: float, lower: float, bend: Vector2) -> Array[Vector2i]:
	var middle := Bone.joint(Vector2(root), Vector2(tip), upper, lower, bend)
	return [root, Vector2i(middle.round()), tip]
