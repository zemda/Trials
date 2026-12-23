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
## lights on the added row from the right, out as soon as its thread is gone
@export var candles: Array[Sprite2D] = []
@export var thread := Color(0.88, 0.82, 0.72)
@export_group("Pictures")
## the edges he ran on
@export var run: Texture2D
@export var row: Texture2D
## what stays under the cloth when the row is out
@export var warp: Texture2D

## share of the added row that is pulled out again, from the right
var undone := 0.0
## where the thread is held that comes out of it, INF is nowhere
var _hand := Vector2.INF
## he who lies in the added row
var _lain: WovenFigure

const HEM := 32.0
const STRIP := 112.0
const BLACK := Color(0.1, 0.1, 0.1)
const LAIN := 1.4
## of the added row, what he lies on
const BIER := 112.0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint():
		return
	var size := texture.get_size()
	if adds_row:
		_lain = _sew_him(Vector2(21.0 * LAIN, 10.0 + (size.y + BIER) * shrink - 9.5 * LAIN), -PI * 0.5, _lying(), 0.5, LAIN)
	if not LoomMemory.is_black(index):
		for each in LoomMemory.figures_of(index):
			if not each.is_empty():
				var at: Vector2 = each.at
				_sew_him(Vector2((at.x - size.x * 0.5) * shrink, 10.0 + (size.y - HEM + at.y) * shrink), 0.0, each.points, each.yaw)


func pull_out(share: float, hand: Vector2) -> void:
	undone = share
	_hand = hand
	if _lain != null:
		_lain.visible = undone < 0.4
	for candle in candles:
		candle.visible = candle.position.x < (0.5 - undone) * texture.get_width() * shrink
	queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var size := texture.get_size()
	var is_black := not Engine.is_editor_hint() and LoomMemory.is_black(index)
	draw_set_transform(Vector2(-size.x * 0.5 * shrink, 10.0), 0.0, Vector2.ONE * shrink)
	draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false, BLACK if is_black else Color.WHITE)
	if adds_row:
		_draw_row(size)
	if not is_black:
		_draw_edges(size)
	draw_set_transform(Vector2.ZERO)


func _draw_row(size: Vector2) -> void:
	var left := size.x * (1.0 - undone)
	var tall := row.get_height()
	if undone < 1.0:
		draw_texture_rect_region(row, Rect2(0.0, size.y, left, tall), Rect2(0.0, 0.0, left, tall))
	if undone > 0.0:
		draw_texture_rect_region(warp, Rect2(left, size.y, size.x - left, warp.get_height()), Rect2(left, 0.0, size.x - left, warp.get_height()))
	if _hand != Vector2.INF:
		var hand := (to_local(_hand) - Vector2(-size.x * 0.5 * shrink, 10.0)) / shrink
		draw_line(Vector2(left, size.y + tall * 0.5), hand, thread, 6.0)


func _draw_edges(size: Vector2) -> void:
	var sewn: Array[PackedVector2Array] = []
	if not Engine.is_editor_hint():
		sewn = LoomMemory.edges_of(index)
	for k in 3:
		var y := size.y - HEM - (k + 1) * STRIP - 1.0
		for part in sewn[k] if k < sewn.size() else PackedVector2Array([Vector2(0.0, size.x)]):
			draw_texture_rect(run, Rect2(part.x, y, part.y - part.x, run.get_height()), true)


func _sew_him(at: Vector2, turn: float, points: PackedVector2Array, yaw: float, size := him) -> WovenFigure:
	var figure := WovenFigure.new()
	figure.self_modulate = thread
	figure.position = at
	figure.rotation = turn
	figure.scale = Vector2.ONE * size
	figure.show_as(points, yaw)
	add_child(figure)
	return figure


func _lying() -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(RigPose.COUNT)
	for joint: Array in [[RigPose.HIPS, 0, -13], [RigPose.CHEST, 1, -24], [RigPose.HEAD, 1, -27], [RigPose.ELBOW_L, -5, -20], [RigPose.HAND_L, -7, -13],
			[RigPose.ELBOW_R, 6, -19], [RigPose.HAND_R, 8, -12], [RigPose.KNEE_L, -3, -6], [RigPose.FOOT_L, -4, 1], [RigPose.KNEE_R, 3, -6], [RigPose.FOOT_R, 5, 1]]:
		points[joint[0]] = Vector2(joint[1], joint[2])
	return points
