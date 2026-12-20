class_name RigSnapshot
extends RigGroup


var pose := RigPose.new()
var _canvas: _DrawCanvas


func _init() -> void:
	_canvas = _DrawCanvas.new()
	_canvas.pose = pose
	add_child(_canvas)


func set_pose(from: RefCounted) -> void:
	pose.copy_from(from)
	_canvas.queue_redraw()


class _DrawCanvas extends Node2D:
	var pose: RigPose

	func _init() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if pose != null:
			RigPainter.paint(self, pose)
