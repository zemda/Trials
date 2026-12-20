extends RefCounted
## Draws a pose on the figure's pixel grid: sprites on whole cells, limbs as pixel lines between cells.
## Shared by the live figure and the limp body.

const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const LegStyle := preload("res://core/rig/leg_style.gd")
const DEFAULT_LEGS := preload("res://nodes/player/rig/legs/cycle.tres")
const Grid := preload("res://core/rig/pixel_grid.gd")
const HEAD := preload("res://assets/sprites/player/rig/rig_head.svg")
const EYE := preload("res://assets/sprites/player/rig/rig_eye.svg")
const EYE_SHUT := preload("res://assets/sprites/player/rig/rig_eye_shut.svg")
const View := preload("res://core/rig/body_view.gd")
const FRONT: View = preload("res://nodes/player/rig/views/front.tres")
const SIDE: View = preload("res://nodes/player/rig/views/side.tres")
const FOOT := preload("res://assets/sprites/player/rig/rig_foot.svg")

## first and last head column an eye may start in
const EYE_ROOM := Vector2i(2, 8)
const HEAD_SIZE := Vector2i(12, 8)
## arm cells redrawn over the line with the fist
const WRIST := 3
const ANKLE := Vector2i(0, -2)
const Bone := preload("res://core/rig/two_bone.gd")
## segment lengths in cells, elbows bend back and down
const THIGH := 2.6
const SHIN := 2.6
const UPPER_ARM := 1.3
const FOREARM := 1.3
const GRIP_BEND := Vector2(0.0, 1.0)


## With world_grid the figure's cells line up with a fixed grid in the world instead of following the body,
## so a planted foot keeps its pixel while the body moves over it.
static func paint(canvas: CanvasItem, pose: Pose, alpha := 1.0, world_grid := false) -> void:
	draw(Grid.new(canvas), pose, alpha, world_grid)


## The hands that grip something, drawn on a layer above the line they hold.
static func paint_grip(canvas: CanvasItem, pose: Pose, world_grid := false) -> void:
	draw_grip(Grid.new(canvas), pose, world_grid)


static func draw(grid: Grid, pose: Pose, alpha := 1.0, world_grid := false) -> void:
	if pose.hidden:
		return
	var white := Color(1.0, 1.0, 1.0, alpha)
	var black := Color(0.0, 0.0, 0.0, alpha)
	var p := pose.points
	var origin := _origin(pose, world_grid)
	grid.begin(origin, pose.facing, Pose.PIXEL)
	var view := _view(pose)
	var body := _cell(pose, origin, p[Pose.TORSO])
	var chest := Rect2i(body + view.torso_at, Vector2i(view.torso.get_size()))
	var head := _cell(pose, origin, p[Pose.HEAD]) + view.head_at
	head.y = maxi(head.y, body.y - HEAD_SIZE.y)
	var style: LegStyle = pose.legs if pose.legs != null else DEFAULT_LEGS
	var hips: Array[Vector2i] = [body + view.hips[0], body + view.hips[1]]
	var feet := _feet(pose, origin, chest, hips, style)
	var arms: Array[Array] = [_arm(pose, origin, 0), _arm(pose, origin, 1)]
	for arm: Array[Vector2i] in arms:
		grid.limb(arm, 1, Color.TRANSPARENT, black)
	var legs: Array[Array] = []
	for i in 2:
		var ankle := feet[i] + ANKLE
		if style.joined_feet:
			ankle.y = maxi(ankle.y, hips[i].y)
		var leg: Array[Vector2i] = []
		if hips[i].y <= ankle.y:
			leg = Grid.path(_leg(style, hips[i], ankle, feet[i].y < feet[1 - i].y))
		legs.append(leg)
		grid.limb(leg, 2, Color.TRANSPARENT, black)
	var lifted := 0 if feet[0].y < feet[1].y else 1
	for i: int in [lifted, 1 - lifted]:
		grid.sprite(FOOT, feet[i] + view.foot_at, white)
	for leg: Array[Vector2i] in legs:
		grid.limb(leg, 2, white, Color.TRANSPARENT)
	grid.sprite(view.torso, chest.position, white)
	grid.sprite(HEAD, head, white)
	var look := Vector2i(roundi(pose.eyes.x), roundi(pose.eyes.y))
	look.x = clampi(look.x, EYE_ROOM.x - view.eyes[0].x, EYE_ROOM.y - view.eyes[-1].x)
	for eye in view.eyes:
		var at := head + eye + look
		if pose.blink:
			grid.sprite(EYE_SHUT, at + Vector2i(0, 1), white)
		else:
			grid.sprite(EYE, at, white)
	for arm: Array[Vector2i] in [_round_body(arms[1], chest, head), arms[0]]:
		for c in arm.slice(1):
			var edge := Rect2i(c.x - 1, c.y, 3, 2).intersection(chest)
			if not view.arms_apart and c.y > arm[0].y and edge.has_area():
				grid.fill(edge, black)
		grid.limb(arm, 1, white, Color.TRANSPARENT)
	grid.end()


## A fist closes over the line it holds.
static func draw_grip(grid: Grid, pose: Pose, world_grid := false) -> void:
	if pose.hidden:
		return
	var origin := _origin(pose, world_grid)
	grid.begin(origin, pose.facing, Pose.PIXEL)
	for i in 2:
		if pose.gripping[i] == 1:
			grid.limb(_arm(pose, origin, i).slice(-WRIST), 1, Color.WHITE, Color.TRANSPARENT)
	grid.end()


static func _view(pose: Pose) -> View:
	return SIDE if pose.turned else FRONT


static func _origin(pose: Pose, world_grid: bool) -> Vector2:
	var origin := pose.points[Pose.GRID]
	if world_grid:
		origin.x = floorf(origin.x / Pose.PIXEL) * Pose.PIXEL
	return origin


static func _cell(pose: Pose, origin: Vector2, point: Vector2) -> Vector2i:
	return Grid.cell(point, origin, pose.facing, Pose.PIXEL)


## Two feet closer than the style allows would draw as one stick, so the far one steps aside. Joined feet stay under
## their hips and pass each other lifted instead.
static func _feet(pose: Pose, origin: Vector2, chest: Rect2i, hips: Array[Vector2i], style: LegStyle) -> Array[Vector2i]:
	var feet: Array[Vector2i] = []
	for i in 2:
		var foot := _cell(pose, origin, pose.points[Pose.FOOT_NEAR + i] - Vector2(0.0, Pose.PIXEL * 0.5))
		if style.joined_feet:
			foot.y = maxi(foot.y, hips[i].y + 1)
		if style.spread > 0:
			foot.x = clampi(foot.x, hips[i].x - style.spread, hips[i].x + style.spread)
		feet.append(foot)
	var gap := feet[0].x - feet[1].x
	var passing := style.joined_feet and feet[0].y != feet[1].y
	if absi(gap) < style.feet_apart and not passing:
		feet[1].x = feet[0].x - style.feet_apart * (1 if gap >= 0 else -1)
	for i in 2:
		if feet[i].x + 1 >= chest.position.x and feet[i].x - 2 < chest.end.x:
			feet[i].y = maxi(feet[i].y, chest.end.y)
	return feet


static func _leg(style: LegStyle, hip: Vector2i, ankle: Vector2i, lifted: bool) -> Array[Vector2i]:
	if style.knee == Vector2.ZERO or (style.knee_lifted_only and not lifted):
		return [hip, ankle]
	var joints := _joints(hip, ankle, THIGH, SHIN, style.knee)
	joints[1].y = maxi(joints[1].y, hip.y)
	return joints


## One piece from the shoulder to the hand: a drawn shape, bent at the elbow round what the hand grips, or a free
## arm. Seen from the front an arm stays on its own side, side-on it swings past the chest.
static func _arm(pose: Pose, origin: Vector2, i: int) -> Array[Vector2i]:
	var view := _view(pose)
	var shoulder := _cell(pose, origin, pose.points[Pose.TORSO]) + view.shoulders[i]
	var hand := _cell(pose, origin, pose.points[Pose.HAND_NEAR + i])
	var side := 1 if i == 0 or not view.arms_apart else -1
	if pose.gripping[i] == 1:
		return Grid.path(_joints(shoulder, hand, UPPER_ARM, FOREARM, GRIP_BEND), true)
	var shape := pose.arm_shapes[i]
	if not shape.is_empty():
		var joints: Array[Vector2i] = [shoulder]
		for joint in shape:
			joints.append(shoulder + Vector2i(roundi(joint.x) * side, roundi(joint.y)))
		return Grid.path(joints, true)
	var reach := hand - _cell(pose, origin, pose.points[Pose.SHOULDER_NEAR + i])
	hand = shoulder + reach.clamp(-view.arm_reach, view.arm_reach)
	if not view.arms_apart:
		return Grid.path([shoulder, hand], true)
	var out := Vector2i(shoulder.x + side, shoulder.y)
	hand.x = out.x + maxi((hand.x - out.x) * side, 0) * side
	return Grid.path([shoulder, out, hand], true)


## The cells of an arm that show round the body. If it emerges past the body it stays joined from the last hidden
## cell; if it ends behind the body it stays tucked behind it.
static func _round_body(arm: Array[Vector2i], body: Rect2i, head: Vector2i) -> Array[Vector2i]:
	var chest := body.grow_individual(-1, 0, -1, 0)
	var face := Rect2i(head + Vector2i.ONE, HEAD_SIZE - Vector2i(2, 2))
	var behind: Array[bool] = []
	var last := -1
	for i in arm.size():
		behind.append(chest.has_point(arm[i]) or face.has_point(arm[i]))
		if behind[i]:
			last = i
	var emerges := not behind[-1]
	var shown: Array[Vector2i] = []
	for i in arm.size():
		if not behind[i] or (emerges and i == last):
			shown.append(arm[i])
	return shown


static func _joints(root: Vector2i, tip: Vector2i, upper: float, lower: float, bend: Vector2) -> Array[Vector2i]:
	var middle := Bone.joint(Vector2(root), Vector2(tip), upper, lower, bend)
	return [root, Vector2i(middle.round()), tip]
