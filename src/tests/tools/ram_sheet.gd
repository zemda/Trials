extends Node2D
##   tools/godot.sh --resolution 1654x960 res://tests/tools/ram_sheet.tscn -- <output png> [lethal]

const RAM := preload("res://nodes/enemy/ram/Ram.tscn")
const GAP := 100.0
const POSES: Array[String] = ["state_idle", "state_charge", "state_stun"]


func _ready() -> void:
	var out := OS.get_cmdline_user_args()
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(GAP * 8.0, 16.0)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector2(GAP * 1.5, 8.0)
	add_child(floor_body)
	var backdrop := CanvasLayer.new()
	backdrop.layer = -10
	var fill := ColorRect.new()
	fill.color = Color(0.07, 0.07, 0.1)
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(fill)
	add_child(backdrop)
	var rams: Array[Ram] = []
	for i in POSES.size():
		var ram: Ram = RAM.instantiate()
		ram.lethal = out.size() > 1
		ram.position = Vector2(GAP * i, 0.0)
		add_child(ram)
		rams.append(ram)
	var camera := Camera2D.new()
	camera.zoom = Vector2(0.95, 0.95)
	camera.position = Vector2(GAP + 40.0, -25.0)
	add_child(camera)
	await _frames(10)
	for i in rams.size():
		var state: Node = rams[i].fsm.get_node(POSES[i])
		rams[i].fsm.change_state(state)
	await _frames(7)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out[0])
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
