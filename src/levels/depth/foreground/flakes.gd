class_name Flakes
extends MultiMeshInstance2D
## Ash or embers between the eye and the level, further forward than the play plane by depth_scale.

@export_range(1.0, 3.0) var depth_scale := 1.7
@export var count := 9
## px of one picture of the texture
@export var picture := 12.0
## px around the player in which a flake is gone, it fades over as much again, 0 for never
@export var clearing := 0.0

var _player: Node2D


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var quad := QuadMesh.new()
	quad.size = Vector2(picture, picture)
	multimesh = MultiMesh.new()
	multimesh.mesh = quad
	multimesh.instance_count = count
	for i in count:
		multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(Vector2(-4096.0, -4096.0), Vector2(8192.0, 8192.0)))


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _follow_view() -> void:
	global_position = DepthPlane.view_center(get_viewport())
	set_instance_shader_parameter(&"travel", global_position * depth_scale)
	if clearing > 0.0 and is_instance_valid(_player):
		var chest := _player.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT - global_position
		set_instance_shader_parameter(&"clear", Vector3(chest.x, chest.y, clearing))
