extends RefCounted
## Draws a pose on the figure's pixel grid: sprites on whole cells, the body and limbs as outlined pixel lines between
## cells. The far arm and leg are shaded and go behind the body. Shared by the live figure and the limp body.

const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const Grid := preload("res://core/rig/pixel_grid.gd")
const Bone := preload("res://core/rig/two_bone.gd")
const HEAD := preload("res://assets/sprites/player/rig/rig_head.svg")
const EYE := preload("res://assets/sprites/player/rig/rig_eye.svg")
const EYE_SHUT := preload("res://assets/sprites/player/rig/rig_eye_shut.svg")
const HEART := preload("res://assets/sprites/player/rig/rig_heart.svg")
const FOOT := preload("res://assets/sprites/player/rig/rig_foot.svg")

const HEAD_HALF := Vector2i(6, 5)
const EYES: Array[Vector2i] = [Vector2i(4, 4), Vector2i(8, 4)]
const EYE_ROOM := Vector2i(2, 8)
const HEART_AT := Vector2i(-2, 2)
const FOOT_AT := Vector2i(-2, -2)
const ANKLE := Vector2i(0, -1)
const TORSO_WIDTH := 10
const TORSO_ROWS := 7
const SHADE := 0.6
## segment lengths in cells, knees bend forward and elbows back and down
const THIGH := 5.5
const SHIN := 5.5
const UPPER_ARM := 4.0
const FOREARM := 4.0
const KNEE_BEND := Vector2(1.0, -0.2)
const ELBOW_BEND := Vector2(-1.0, 1.0)


## With world_grid the figure's cells line up with a fixed grid in the world instead of following the body,
## so a planted foot keeps its pixel while the body moves over it.
static func paint(canvas: CanvasItem, pose: Pose, alpha := 1.0, world_grid := false) -> void:
	if pose.hidden:
		return
	var white := Color(1.0, 1.0, 1.0, alpha)
	var shade := Color(SHADE, SHADE, SHADE, alpha)
	var black := Color(0.0, 0.0, 0.0, alpha)
	var clear := Color.TRANSPARENT
	var origin := pose.points[Pose.GRID]
	if world_grid:
		origin.x = floorf(origin.x / Pose.PIXEL) * Pose.PIXEL
	Grid.begin(canvas, origin, pose.facing, Pose.PIXEL)
	_arm(canvas, pose, origin, 1, shade, black)
	_leg(canvas, pose, origin, 1, shade, black)
	_leg(canvas, pose, origin, 0, clear, black)
	var chest := _cell(pose, origin, pose.points[Pose.CHEST])
	var pelvis := _cell(pose, origin, pose.points[Pose.PELVIS])
	var width := TORSO_WIDTH + clampi(TORSO_ROWS - absi(pelvis.y - chest.y), -1, 1)
	Grid.limb(canvas, [chest, pelvis], width, white, black, true)
	Grid.sprite(canvas, HEART, chest + HEART_AT, white)
	_leg(canvas, pose, origin, 0, white, clear)
	_head(canvas, pose, origin, white)
	_arm(canvas, pose, origin, 0, white, black)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _head(canvas: CanvasItem, pose: Pose, origin: Vector2, white: Color) -> void:
	var head := _cell(pose, origin, pose.points[Pose.HEAD]) - HEAD_HALF
	Grid.sprite(canvas, HEAD, head, white)
	var look := Vector2i(roundi(pose.eyes.x), roundi(pose.eyes.y))
	for eye in EYES:
		var at := head + Vector2i(clampi(eye.x + look.x, EYE_ROOM.x, EYE_ROOM.y), eye.y + look.y)
		if pose.blink:
			Grid.sprite(canvas, EYE_SHUT, at + Vector2i(0, 1), white)
		else:
			Grid.sprite(canvas, EYE, at, white)


## The leg's outline when fill is clear, else its foot and fill, so the outline can go behind the body.
static func _leg(canvas: CanvasItem, pose: Pose, origin: Vector2, i: int, fill: Color, edge: Color) -> void:
	var hip := _cell(pose, origin, pose.points[Pose.HIP_NEAR + i])
	var foot := _cell(pose, origin, pose.points[Pose.FOOT_NEAR + i] - Vector2(0.0, Pose.PIXEL * 0.5))
	var joints := _joints(hip, foot + ANKLE, THIGH, SHIN, KNEE_BEND)
	if edge.a > 0.0:
		Grid.limb(canvas, joints, 2, Color.TRANSPARENT, edge)
	if fill.a > 0.0:
		Grid.sprite(canvas, FOOT, foot + FOOT_AT, fill)
		Grid.limb(canvas, joints, 2, fill, Color.TRANSPARENT)


static func _arm(canvas: CanvasItem, pose: Pose, origin: Vector2, i: int, fill: Color, edge: Color) -> void:
	var shoulder := _cell(pose, origin, pose.points[Pose.SHOULDER_NEAR + i])
	var hand := _cell(pose, origin, pose.points[Pose.HAND_NEAR + i])
	Grid.limb(canvas, _joints(shoulder, hand, UPPER_ARM, FOREARM, ELBOW_BEND), 1, fill, edge)


static func _cell(pose: Pose, origin: Vector2, point: Vector2) -> Vector2i:
	return Grid.cell(point, origin, pose.facing, Pose.PIXEL)


static func _joints(root: Vector2i, tip: Vector2i, upper: float, lower: float, bend: Vector2) -> Array[Vector2i]:
	var middle := Bone.joint(Vector2(root), Vector2(tip), upper, lower, bend)
	return [root, Vector2i(middle.round()), tip]
