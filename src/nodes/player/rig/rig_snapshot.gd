class_name RigSnapshot
extends RigGroup


var pose := RigPose.new()
## draws it onto a canvas
var painter := RigPainter.paint
var _canvas: _DrawCanvas


func _init() -> void:
	_canvas = _DrawCanvas.new()
	_canvas.snapshot = self
	add_child(_canvas)


func set_pose(from: RefCounted) -> void:
	pose.copy_from(from)
	_canvas.queue_redraw()


## between two ticks of a figure that moves
func show_between(from: RigPose, to: RigPose) -> void:
	pose.blend(from, to, Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0)
	_canvas.queue_redraw()


class _DrawCanvas extends Node2D:
	var snapshot: RigSnapshot

	func _init() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		snapshot.painter.call(self, snapshot.pose)
