class_name ForegroundMotes
extends CPUParticles2D


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _follow_view() -> void:
	global_position = DepthPlane.view_center(get_viewport())
