@tool
class_name HungCloth
extends Node2D
## A cloth he has woven earlier, hung up small: its holes are his, he is in it in white, one he has skipped is black. Its place is the middle of its rod.

## which picture of the loom, the first is 0
@export var index := 1
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
@export_range(0.1, 1.0) var shrink := 0.3:
	set(value):
		shrink = value
		queue_redraw()
## he is not quite as small as the picture
@export var him := 0.45
## somebody has woven one more row under it, there he lies
@export var adds_row := false:
	set(value):
		adds_row = value
		queue_redraw()
@export var thread := Color(0.95, 0.93, 0.88)

const HEM := 32.0
const STRIP := 112.0
const BLACK := Color(0.1, 0.1, 0.1)


func _draw() -> void:
	if texture == null:
		return
	var size := texture.get_size()
	var is_black := not Engine.is_editor_hint() and LoomMemory.is_black(index)
	draw_set_transform(Vector2(-size.x * 0.5 * shrink, 10.0), 0.0, Vector2.ONE * shrink)
	draw_rect(Rect2(-24.0, -34.0, size.x + 48.0, 14.0), Color(0.3, 0.25, 0.23))
	for i in 11:
		draw_line(Vector2(i * size.x * 0.1, -20.0), Vector2(i * size.x * 0.1, 0.0), Color(0.6, 0.56, 0.52), 3.0)
	draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false, BLACK if is_black else Color.WHITE)
	if adds_row:
		draw_rect(Rect2(0.0, size.y, size.x, 74.0), Color(0.12, 0.1, 0.14))
		draw_line(Vector2(0.0, size.y + 74.0), Vector2(size.x, size.y + 74.0), thread, 6.0)
	if not is_black:
		_draw_edges(size)
	draw_set_transform(Vector2.ZERO)
	if adds_row:
		_draw_lying(Vector2(0.0, 10.0 + (size.y + 68.0) * shrink))
	if not is_black and not Engine.is_editor_hint():
		for each in LoomMemory.figures_of(index):
			if not each.is_empty():
				var at: Vector2 = each.at
				_draw_him(Vector2((at.x - size.x * 0.5) * shrink, 10.0 + (size.y - HEM + at.y) * shrink), 0.0, each.points)


func _draw_edges(size: Vector2) -> void:
	var sewn: Array[PackedVector2Array] = []
	if not Engine.is_editor_hint():
		sewn = LoomMemory.edges_of(index)
	for k in 3:
		var y := size.y - HEM - (k + 1) * STRIP + 3.0
		for run in sewn[k] if k < sewn.size() else PackedVector2Array([Vector2(0.0, size.x)]):
			draw_line(Vector2(run.x, y), Vector2(run.y, y), thread, 6.0)


func _draw_him(at: Vector2, turn: float, points: PackedVector2Array) -> void:
	draw_set_transform(at, turn, Vector2.ONE * him)
	WovenFigure.sew(self, points, thread)
	draw_set_transform(Vector2.ZERO)


func _draw_lying(at: Vector2) -> void:
	var points := PackedVector2Array()
	points.resize(RigPose.COUNT)
	for joint: Array in [[RigPose.HIPS, 0, -13], [RigPose.CHEST, 1, -24], [RigPose.HEAD, 1, -27], [RigPose.ELBOW_L, -5, -20], [RigPose.HAND_L, -7, -13],
			[RigPose.ELBOW_R, 6, -19], [RigPose.HAND_R, 8, -12], [RigPose.KNEE_L, -3, -6], [RigPose.FOOT_L, -4, 1], [RigPose.KNEE_R, 3, -6], [RigPose.FOOT_R, 5, 1]]:
		points[joint[0]] = Vector2(joint[1], joint[2])
	_draw_him(at + Vector2(16.0 * him, -5.0 * him), -PI * 0.5, points)
