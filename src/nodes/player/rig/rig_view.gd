extends "res://core/rig/tick_view.gd"
## The player's figure, with an overlay of bones, targets and footholds for debugging.

const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const Painter := preload("res://nodes/player/rig/rig_painter.gd")

const BONE := Color(0.3, 1.0, 0.5)
const TARGET := Color(1.0, 0.85, 0.2)
const STEP := Color(0.3, 0.8, 1.0)
const CONTACT := Color(1.0, 0.3, 0.3)

var debug := false
## Puts the figure on a grid fixed in the world, see the painter.
var world_grid := false:
	set(value):
		world_grid = value
		painter = Painter.paint.bind(1.0, value)
## Points the debug overlay marks this tick: hand targets, step targets and ground contacts.
var marks := {}
## Above the ropes, chains and hook lines, so the hands that hold them show in front.
var grip := GripLayer.new()


func _ready() -> void:
	super._ready()
	grip.view = self
	add_child(grip)
	setup(Pose, Painter.paint.bind(1.0, world_grid))


func _draw_over(pose: RefCounted) -> void:
	if debug and not pose.hidden:
		_draw_debug(pose)


func _draw_debug(pose: Pose) -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var p := pose.points
	for pair in [[Pose.HIP_NEAR, Pose.FOOT_NEAR], [Pose.HIP_FAR, Pose.FOOT_FAR], [Pose.SHOULDER_NEAR, Pose.HAND_NEAR],
			[Pose.SHOULDER_FAR, Pose.HAND_FAR]]:
		draw_line(p[pair[0]], p[pair[1]], BONE, 0.5)
		for joint in pair:
			draw_rect(Rect2(p[joint] - Vector2(0.5, 0.5), Vector2.ONE), BONE)
	for at in marks.get("hands", PackedVector2Array()):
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

	var view: Node2D

	func _init() -> void:
		z_index = Z

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if view.shown_pose() != null:
			Painter.paint_grip(self, view.shown_pose(), view.world_grid)
