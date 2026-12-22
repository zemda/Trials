class_name ChurchFront
extends TickView
## The rail over his knees, the bell and the strings.

const RAIL_AT := Vector2(-22.0, -17.0)
const BELL_AT := Vector2(0.5, -83.0)
const BELL_HUB := Vector2(7.0, 1.0)
## on the cross and on the church
const STRINGS: Array[Vector4] = [Vector4(-58.0, 5.0, -34.0, -43.0), Vector4(-22.0, 5.0, -10.0, -90.0), Vector4(22.0, 5.0, 12.0, -90.0), Vector4(58.0, 5.0, 34.0, -43.0)]
const STRING := Color(HousePainter.PLAIN, 0.42)

@export var rail: Texture2D
@export var bell: Texture2D

var water := 0.0


func _init() -> void:
	setup(ChurchPose, _paint)


func _paint(canvas: CanvasItem, pose: ChurchPose) -> void:
	var center := DepthPlane.view_center(get_viewport())
	var size := HousePainter.size_at(pose.at.y)
	set_instance_shader_parameter(HouseFigure.DEPTH, pose.at.y)
	set_instance_shader_parameter(HouseFigure.WATERLINE, center.y + (water - center.y) * size)
	var seen := Transform2D(0.0, Vector2.ONE * size, 0.0, center * (1.0 - size))
	var ground := Vector2(pose.at.x, pose.floor_y)
	canvas.draw_set_transform_matrix(seen)
	for string in STRINGS:
		canvas.draw_line(pose.cross + Vector2(string.x, string.y), ground + Vector2(string.z, string.w), STRING, 1.0)
	canvas.draw_texture(rail, ground + RAIL_AT, HousePainter.BODY)
	canvas.draw_set_transform_matrix(seen * Transform2D(pose.swing, ground + BELL_AT))
	canvas.draw_texture(bell, -BELL_HUB, HousePainter.BODY)
