class_name DepthPlane
extends Node2D

## Apparent size against the play plane: below 1 sits behind it, above 1 in front.
@export_range(0.01, 2.0, 0.01) var depth_scale := 1.0

var _picture := Transform2D.IDENTITY


static func view_rect(viewport: Viewport) -> Rect2:
	return viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()


static func view_center(viewport: Viewport) -> Vector2:
	return view_rect(viewport).get_center()


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _ready() -> void:
	_follow_view()


func _follow_view() -> void:
	var center := view_center(get_viewport())
	global_transform = Transform2D(0.0, Vector2.ONE * depth_scale, 0.0, center * (1.0 - depth_scale)) * _picture


## see DepthDressing.hang
func hang(picture: Transform2D) -> void:
	_picture = picture
	_follow_view()
	reset_physics_interpolation()
