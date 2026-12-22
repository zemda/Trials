extends PlayerState

var _rope: Climbable = null


func _enter() -> void:
	# entered only when attach_rope was pressed with a rope in reach
	_rope = Climbable.find_in_reach(player)
	if _rope:
		_rope.grab(player)
		player.abilities.refill_dash()
	player.is_attached_to_rope = _rope != null


func _exit() -> void:
	if _rope:
		_rope.let_go()
		_rope = null
	player.is_attached_to_rope = false


func update(delta: float) -> void:
	if _rope == null:
		return
	if Input.is_action_just_pressed("jump_off_rope"):
		_jump_off()
		return
	var axis := input_axis()
	var climb_axis := Input.get_axis("climb_rope_up", "climb_rope_down")
	player.velocity = _rope.swing(axis, climb_axis, delta)
	if not _rope.is_held():
		_rope = null
		player.is_attached_to_rope = false
	if axis:
		player.update_sprite_flip(axis)
	player.update_animations(0)


func _transition() -> int:
	if _rope == null:
		return states.IDLE if player.is_on_floor() else states.JUMP
	return states.NONE


func _jump_off() -> void:
	player.velocity += _rope.jump_impulse(player.velocity)
	_rope.let_go()
	_rope = null
	player.is_attached_to_rope = false
	player.play_jump_sound()
