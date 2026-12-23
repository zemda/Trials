class_name ChurchHand
extends TickView

const HELD_AT := Vector2(96.0, 428.0)
const VEIL := 90.0

@export var hand: Texture2D


func _init() -> void:
	setup(ChurchPose, _paint)


func _paint(canvas: CanvasItem, pose: ChurchPose) -> void:
	var center := DepthPlane.view_center(get_viewport())
	var size := HousePainter.size_at(pose.at.y)
	set_instance_shader_parameter(HouseFigure.DEPTH, pose.at.y + VEIL)
	set_instance_shader_parameter(HouseFigure.WATERLINE, center.y + 4000.0)
	canvas.draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * size, 0.0, center * (1.0 - size)))
	canvas.draw_texture(hand, pose.cross - HELD_AT, HousePainter.BODY)
