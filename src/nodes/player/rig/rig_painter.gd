class_name RigPainter
extends RefCounted
## draws a pose from the parts of the old sprite, for the live figure, its ghosts and the limp body

## all parts on one sheet, so the renderer draws the figure in one go
const SHEET := preload("res://assets/sprites/player/rig/rig_sheet.svg")
const HEAD := Rect2(0, 0, 24, 16)
const EYE := Vector2(38, 6)
const EYE_SHUT := Vector2(38, 12)
const TORSO_WIDTH := 16
const WAIST := Rect2(26, 0, TORSO_WIDTH, 1)
const SEAT := Rect2(26, 2, TORSO_WIDTH, 2)
const CHEST := Rect2(28, 0, TORSO_WIDTH - 4, 1)
const HEART := Vector2(26, 6)
const HEART_WIDTH := 10
const SOLE := Vector2(44, 12)
const ARM_NEAR := Vector2(44, 0)
const ARM_FAR := Vector2(52, 0)
const ARM_SIZE := Vector2(6, 10)
## limb brushes by width, the edges are the same grown by the outline
const BRUSHES: Array[Rect2] = [Rect2(), Rect2(), Rect2(), Rect2(),
		Rect2(0, 18, 4, 4), Rect2(6, 18, 5, 5), Rect2(13, 18, 6, 6)]
const EDGES: Array[Rect2] = [Rect2(), Rect2(), Rect2(), Rect2(),
		Rect2(21, 18, 8, 8), Rect2(31, 18, 9, 9), Rect2(42, 18, 10, 10)]
const SCALE := Vector2(RigPose.CELL, RigPose.CELL)
const OUTLINE := Vector2(RigLayout.OUTLINE, RigLayout.OUTLINE)
const TORSO_HALF := 8
const EYE_SHUT_ROW := Vector2(0.0, 2.0)
const EYE_SHUT_SIZE := 2.0
## cells at the shoulder where an arm runs into the chest without a line
const SHOULDER_OPEN := 3
const HIP_OPEN := 6
const FIST := 5
## where the resting arms sit from the shoulder's first cell, left and right
const ARM_AT: Array[Vector2] = [Vector2(-4, 0), Vector2(2, 0)]

static var _passing := RigLayout.new()


static func paint(canvas: CanvasItem, pose: RigPose, layout := _passing) -> void:
	if pose.hidden:
		return
	layout.read(pose)
	var near := layout.arms[layout.near]
	var far := layout.arms[1 - layout.near]
	var near_leg := layout.legs[layout.near]
	var far_arm := not far.resting and not far.hidden
	if not near.resting:
		_edge(canvas, near)
	if far_arm:
		_edge(canvas, far)
		_fill(canvas, far)
	_seat(canvas, layout)
	_leg(canvas, layout.legs[1 - layout.near])
	_leg(canvas, near_leg)
	_torso(canvas, layout)
	if far_arm:
		_fill(canvas, far, 0, SHOULDER_OPEN)
	if not near_leg.resting:
		_edge(canvas, near_leg, HIP_OPEN)
		_fill(canvas, near_leg)
	_heart(canvas, layout)
	if layout.hanging:
		_near_arm(canvas, near)
	_head(canvas, layout)
	if not layout.hanging and not near.resting:
		_near_arm(canvas, near)
	for side in 2:
		if layout.arms[side].resting:
			_resting_arm(canvas, layout, side)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## only the fists that hold something, for a figure whose ropes run over it
static func paint_held(canvas: CanvasItem, pose: RigPose) -> void:
	_passing.read(pose)
	paint_fists(canvas, pose, _passing)


## the layout has to have read this pose
static func paint_fists(canvas: CanvasItem, pose: RigPose, layout: RigLayout) -> void:
	for side in 2:
		if pose.gripping[side] == 1:
			var arm := layout.arms[side]
			_edge(canvas, arm, arm.count - 1)
			_fill(canvas, arm, arm.count - FIST)


static func _edge(canvas: CanvasItem, limb: RigLayout.Limb, from := 0) -> void:
	canvas.draw_set_transform(limb.origin, 0.0, SCALE)
	var cells := limb.cells
	for section in RigLayout.Limb.SECTIONS:
		var brush := EDGES[limb.width - section]
		for i in range(maxi(from, limb.starts[section]), limb.starts[section + 1]):
			canvas.draw_texture_rect_region(SHEET, Rect2(cells[i] - OUTLINE, brush.size), brush)


static func _fill(canvas: CanvasItem, limb: RigLayout.Limb, from := 0, to := RigLayout.Limb.MOST) -> void:
	canvas.draw_set_transform(limb.origin, 0.0, SCALE)
	var cells := limb.cells
	for section in RigLayout.Limb.SECTIONS:
		var brush := BRUSHES[limb.width - section]
		for i in range(maxi(from, limb.starts[section]), mini(to, limb.starts[section + 1])):
			canvas.draw_texture_rect_region(SHEET, Rect2(cells[i], brush.size), brush)


static func _near_arm(canvas: CanvasItem, arm: RigLayout.Limb) -> void:
	_edge(canvas, arm, SHOULDER_OPEN)
	_fill(canvas, arm)


static func _leg(canvas: CanvasItem, leg: RigLayout.Limb) -> void:
	_edge(canvas, leg)
	if leg.resting:
		var foot := leg.cells[leg.count - 1] + Vector2(-RigLayout.OUTLINE, leg.width)
		var sole := Vector2(leg.width + 2 * RigLayout.OUTLINE, 2.0)
		canvas.draw_texture_rect_region(SHEET, Rect2(foot, sole), Rect2(SOLE, sole))
	_fill(canvas, leg)


static func _seat(canvas: CanvasItem, layout: RigLayout) -> void:
	canvas.draw_set_transform(layout.origin, 0.0, SCALE)
	var at := Vector2(layout.torso[layout.torso_rows - 1] - TORSO_HALF, layout.torso_top + layout.torso_rows)
	canvas.draw_texture_rect_region(SHEET, Rect2(at, SEAT.size), SEAT)


static func _torso(canvas: CanvasItem, layout: RigLayout) -> void:
	canvas.draw_set_transform(layout.origin, 0.0, SCALE)
	var row := 0
	while row < layout.torso_rows:
		var next := _straight(layout, row, layout.torso_rows)
		var part := Rect2(layout.torso[row] - TORSO_HALF, layout.torso_top + row, TORSO_WIDTH, next - row)
		canvas.draw_texture_rect_region(SHEET, part, WAIST)
		row = next


## over the legs, so it stays whole
static func _heart(canvas: CanvasItem, layout: RigLayout) -> void:
	canvas.draw_set_transform(layout.origin, 0.0, SCALE)
	var first := layout.heart_top - layout.torso_top
	var last := mini(first + RigLayout.HEART_ROWS, layout.torso_rows)
	var row := first
	while row < last:
		var next := _straight(layout, row, last)
		var middle := layout.torso[row]
		var y := layout.torso_top + row
		var tall := next - row
		canvas.draw_texture_rect_region(SHEET, Rect2(middle - CHEST.size.x * 0.5, y, CHEST.size.x, tall), CHEST)
		canvas.draw_texture_rect_region(SHEET, Rect2(middle + layout.heart_shift, y, HEART_WIDTH, tall),
				Rect2(HEART + Vector2(0.0, row - first), Vector2(HEART_WIDTH, tall)))
		row = next


## the row after the last one straight under this one
static func _straight(layout: RigLayout, row: int, end: int) -> int:
	var next := row + 1
	while next < end and layout.torso[next] == layout.torso[row]:
		next += 1
	return next


static func _head(canvas: CanvasItem, layout: RigLayout) -> void:
	canvas.draw_set_transform(layout.origin, 0.0, SCALE)
	canvas.draw_texture_rect_region(SHEET, Rect2(layout.head, HEAD.size), HEAD)
	for eye in layout.eyes:
		if eye.size.x <= 0.0:
			continue
		if layout.eyes_shut:
			var lid := Vector2(eye.size.x, EYE_SHUT_SIZE)
			canvas.draw_texture_rect_region(SHEET, Rect2(layout.head + eye.position + EYE_SHUT_ROW, lid), Rect2(EYE_SHUT, lid))
		else:
			canvas.draw_texture_rect_region(SHEET, Rect2(layout.head + eye.position, eye.size), Rect2(EYE, eye.size))


static func _resting_arm(canvas: CanvasItem, layout: RigLayout, side: int) -> void:
	canvas.draw_set_transform(layout.origin, 0.0, SCALE)
	var arm := Rect2(ARM_NEAR if side == layout.near else ARM_FAR, ARM_SIZE)
	var flip := Vector2(-1.0 if layout.near == 1 else 1.0, 1.0)
	canvas.draw_texture_rect_region(SHEET, Rect2(layout.arms[side].cells[0] + ARM_AT[side], ARM_SIZE * flip), arm)
