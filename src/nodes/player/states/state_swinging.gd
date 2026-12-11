extends FSMState
## Holding a Rope. move_left/move_right pump the swing, climb_rope_up and
## climb_rope_down move along the rope and jump_off_rope lets go with the
## swing's velocity plus a jump. The Rope computes the motion; this state feeds
## it the input and hands its velocity to the player's move_and_slide.

var _rope: Rope = null


func _enter() -> void:
	# The other states enter SWINGING only when attach_rope was pressed with a rope in reach.
	_rope = Rope.find_in_reach(host)
	if _rope:
		_rope.grab(host)
	host.is_attached_to_rope = _rope != null


func _exit() -> void:
	# Leaving without jumping (death, respawn) just lets go of the rope.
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


## The player leaves with the velocity it is moving with plus the jump.
func _jump_off() -> void:
	host.velocity += _rope.jump_impulse(host.velocity)
	_rope.let_go()
	_rope = null
	host.is_attached_to_rope = false
	if not host.jump_sound.is_playing():
		host.jump_sound.play()
