extends Node2D
## stands for his own body as stone, the bot puts it somewhere. It rides on a hand like the real one


func _enter_tree() -> void:
	add_to_group(GiantHand.BODIES)
	visible = false


func _physics_process(_delta: float) -> void:
	if not visible:
		return
	for hand: GiantHand in get_tree().current_scene.find_children("*", "GiantHand", true, false):
		if hand.over_floor(global_position, GiantHand.GRASP):
			global_position.y = hand.global_position.y


func _draw() -> void:
	draw_rect(Rect2(-7.0, -31.0, 14.0, 31.0), Color(0.6, 0.6, 0.55))
