class_name RigView
extends TickView
## The player's figure, with an overlay of bones, targets and footholds for debugging.


const BONE := Color(0.3, 1.0, 0.5)
const TARGET := Color(1.0, 0.85, 0.2)
const STEP := Color(0.3, 0.8, 1.0)
const CONTACT := Color(1.0, 0.3, 0.3)
const BONES: Array[Vector2i] = [Vector2i(RigPose.HIPS, RigPose.CHEST), Vector2i(RigPose.CHEST, RigPose.HEAD),
		Vector2i(RigPose.SHOULDER_L, RigPose.ELBOW_L), Vector2i(RigPose.ELBOW_L, RigPose.HAND_L),
		Vector2i(RigPose.SHOULDER_R, RigPose.ELBOW_R), Vector2i(RigPose.ELBOW_R, RigPose.HAND_R),
		Vector2i(RigPose.HIP_L, RigPose.KNEE_L), Vector2i(RigPose.KNEE_L, RigPose.FOOT_L),
		Vector2i(RigPose.HIP_R, RigPose.KNEE_R), Vector2i(RigPose.KNEE_R, RigPose.FOOT_R)]
const Z := 1

var debug := false
## puts the figure on a grid fixed in the world, see the layout
var world_grid := false:
	set(value):
		world_grid = value
		layout.world_grid = value
var layout := RigLayout.new()
## Points the debug overlay marks this tick: hand targets, step targets and ground contacts.
var marks := {}
## Above the ropes, chains and hook lines, so the hands that hold them show in front.
var grip := GripLayer.new()


func _ready() -> void:
	super._ready()
	grip.view = self
	add_child(grip)
	setup(RigPose, RigPainter.paint.bind(layout))


## whether the drawn figure has a fist on something
func holds() -> bool:
	return _captured and not _current.hidden and _current.holds()


## where the line of the hook ends in his fists part of the way through this tick, INF while it runs on to his chest
func line_held_at(fraction: float) -> Vector2:
	if not _captured or _current.hidden or not _current.line_in_hand:
		return Vector2.INF
	var from: PackedVector2Array = _previous.points
	var to: PackedVector2Array = _current.points
	return (from[RigPose.HAND_L].lerp(to[RigPose.HAND_L], fraction) + from[RigPose.HAND_R].lerp(to[RigPose.HAND_R], fraction)) * 0.5


## a joint of the drawn figure part of the way through this tick, INF without one
func joint_at(joint: int, fraction: float) -> Vector2:
	if not _captured or _current.hidden:
		return Vector2.INF
	var from: PackedVector2Array = _previous.points
	return from[joint].lerp(_current.points[joint], fraction)


func further_fist(from: Vector2, fraction: float) -> Vector2:
	var left := joint_at(RigPose.HAND_L, fraction)
	var right := joint_at(RigPose.HAND_R, fraction)
	return left if left.distance_squared_to(from) > right.distance_squared_to(from) else right


func _draw_over(pose: RefCounted) -> void:
	if debug and not pose.hidden:
		_draw_debug(pose)


func _draw_debug(pose: RigPose) -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for bone in BONES:
		draw_line(pose.points[bone.x], pose.points[bone.y], BONE, 0.5)
	for at in marks.get("hands", PackedVector2Array()):
		if at.is_finite():
			_cross(at, TARGET)
	for at in marks.get("steps", PackedVector2Array()):
		_cross(at, STEP)
	for at in marks.get("contacts", PackedVector2Array()):
		draw_rect(Rect2(at - Vector2(1.5, 0.5), Vector2(3, 1)), CONTACT)


func _cross(at: Vector2, color: Color) -> void:
	draw_line(at - Vector2(2, 2), at + Vector2(2, 2), color, 1.0)
	draw_line(at - Vector2(2, -2), at + Vector2(2, -2), color, 1.0)


class GripLayer extends Node2D:
	const Z := 3

	var view: RigView
	var _shows := false

	func _init() -> void:
		z_index = Z

	func _process(_delta: float) -> void:
		var holds := view.holds()
		if holds or _shows:
			queue_redraw()
		_shows = holds

	func _draw() -> void:
		if view.holds():
			RigPainter.paint_fists(self, view.shown_pose(), view.layout)
