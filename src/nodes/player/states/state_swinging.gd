extends FSMState

var _rope: Rope = null


func _enter() -> void:
	# The other states enter SWINGING only when attach_rope was pressed with a rope in reach.
	_rope = Rope.find_in_reach(host)
	if _rope:
		_rope.grab(host)
		host.abilities.refill_dash()
	host.is_attached_to_rope = _rope != null


func _exit() -> void:
	if _rope:
		_rope.let_go()
		_rope = null
	host.is_attached_to_rope = false


func update(delta: float) -> void:
	if _rope == null:
		return
	if Input.is_action_just_pressed("jump_off_rope"):
		_jump_off()
		return

	var input_axis := Input.get_axis("move_left", "move_right")
	var climb_axis := Input.get_axis("climb_rope_up", "climb_rope_down")
	host.velocity = _rope.swing(input_axis, climb_axis, delta)
	if input_axis:
		host.update_sprite_flip(input_axis)
	host.update_animations(0)


func _transition() -> int:
	if _rope == null:
		return states.IDLE if host.is_on_floor() else states.JUMP
	return states.NONE


func _jump_off() -> void:
	host.velocity += _rope.jump_impulse(host.velocity)
	_rope.let_go()
	_rope = null
	host.is_attached_to_rope = false
	if not host.jump_sound.is_playing():
		host.jump_sound.play()
