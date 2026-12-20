class_name RigSnapshot
extends CanvasGroup

const Pose := preload("res://nodes/player/rig/rig_pose.gd")
const Painter := preload("res://nodes/player/rig/rig_painter.gd")

var pose := Pose.new()
var _canvas: _DrawCanvas


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fit_margin = 6.0
	clear_margin = 6.0
	_canvas = _DrawCanvas.new()
	_canvas.pose = pose
	add_child(_canvas)


func set_pose(from: RefCounted) -> void:
	pose.copy_from(from)
	_canvas.queue_redraw()


class _DrawCanvas extends Node2D:
	var pose: Pose

	func _init() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if pose != null:
			Painter.paint(self, pose)
