class_name PosePicture
extends Sprite2D
## A figure drawn into a small picture of its own, one texel for each of its cells, for a shader that wants it whole.

const SIZE := Vector2i(112, 112)
## where the pose has its root
const MIDDLE := Vector2(56.0, 64.0)

var painter := RigPainter.paint

var _pose := RigPose.new()
var _paper := SubViewport.new()
var _canvas := Node2D.new()


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * RigPose.CELL
	centered = false
	offset = -MIDDLE
	_paper.size = SIZE
	_paper.disable_3d = true
	_paper.transparent_bg = true
	_paper.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_canvas.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.scale = Vector2.ONE / RigPose.CELL
	_canvas.draw.connect(func() -> void: painter.call(_canvas, _pose))
	_paper.add_child(_canvas)
	add_child(_paper)
	texture = _paper.get_texture()


func set_pose(pose: RigPose) -> void:
	_pose.copy_from(pose)
	position = pose.points[RigPose.ROOT]
	_canvas.position = MIDDLE - position / RigPose.CELL
	_canvas.queue_redraw()
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
