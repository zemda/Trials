extends EnemyMove



func update(delta: float) -> void:
	follow_route(delta)
	if not is_navigating():
		host.velocity.x = 0


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key != null and key.pressed and not key.echo and key.physical_keycode == KEY_CTRL:
		var pl = get_tree().get_first_node_in_group(Player.GROUP)
		var global_click_pos = pl.get_global_mouse_position()
		
		print("Global position: ", global_click_pos)
		move_to(global_click_pos)
	


func _transition() -> int:
	return states.NONE
