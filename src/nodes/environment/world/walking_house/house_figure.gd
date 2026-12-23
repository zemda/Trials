class_name HouseFigure
extends TickView

const DEPTH := &"depth"
const DARK := &"dark"
const WATERLINE := &"waterline"

var _painter := HousePainter.new()


func _init() -> void:
	setup(HousePose, _paint)


func build_as(build: HouseBuild, water: float, walks := true, emblem: Texture2D = null) -> void:
	_painter.emblem = emblem
	_painter.build = build
	_painter.walks = walks
	_painter.water = water


func glow_under_water() -> void:
	_painter.glows = true


# no new ticks come while he is dead, blending the last two would shake it
func hold() -> void:
	if _captured:
		_previous.copy_from(_current)


func on_roof(spot: Vector2) -> Transform2D:
	var pose: HousePose = shown_pose()
	var center := DepthPlane.view_center(get_viewport())
	var size := HousePainter.size_at(pose.at.y)
	var place := Vector2(pose.at.x + spot.x, _painter.water - _painter.build.top() + pose.sink + spot.y)
	return Transform2D(0.0, Vector2.ONE * size, 0.0, center + (place - center) * size)


func leg_before_him(foot: HouseFoot, side: int) -> void:
	add_child(NearLeg.new(self, foot, side))


func paint_leg(canvas: CanvasItem, side: int) -> void:
	var pose: HousePose = shown_pose()
	# in another row it is painted with its house
	if _captured and absf(pose.at.y - HouseRows.eye()) < WalkingHouse.HERE:
		_painter.paint_leg(canvas, pose, _stands_in(canvas, pose), side)


func _paint(canvas: CanvasItem, pose: HousePose) -> void:
	_painter.paint(canvas, pose, _stands_in(canvas, pose))


# gives the middle of the picture
func _stands_in(canvas: CanvasItem, pose: HousePose) -> Vector2:
	var center := DepthPlane.view_center(get_viewport())
	var size := HousePainter.size_at(pose.at.y)
	canvas.set_instance_shader_parameter(DEPTH, pose.at.y + pose.haze - HouseRows.eye())
	canvas.set_instance_shader_parameter(DARK, pose.dark)
	canvas.set_instance_shader_parameter(WATERLINE, center.y + (_painter.water - center.y) * size)
	return center
