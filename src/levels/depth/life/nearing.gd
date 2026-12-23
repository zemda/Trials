class_name Nearing
extends Node2D
## Something far off that he comes nearer to all the way: it grows and drifts over the view with the camera.

## px the middle of the view goes from the first door to the last
@export var way := Vector2(416.0, 7600.0)
## px from the middle of the view, at the first door and at the last
@export var from := Vector2.ZERO
@export var to := Vector2.ZERO
@export var grows := Vector2.ONE


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _follow_view() -> void:
	var plane := get_viewport() as VistaPlane
	var center := plane.view_center() if plane != null else DepthPlane.view_center(get_viewport())
	var share := clampf(inverse_lerp(way.x, way.y, center.x), 0.0, 1.0)
	scale = Vector2.ONE * grows.x * pow(grows.y / grows.x, share)
	position = (plane.middle() if plane != null else center) + from.lerp(to, share)
