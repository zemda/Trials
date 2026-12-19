extends PlayerState


func _enter() -> void:
	player.velocity.y += -2
	player.use_grapple_shape(true)
	player.abilities.refill_dash()


func update(_delta: float) -> void:
	player.update_animations(0)
	player.props.push()


func _exit() -> void:
	player.velocity.y += -2
	player.use_grapple_shape(false)


func _transition() -> int:
	if player.is_hooked():
		return states.NONE
	return states.IDLE if player.is_on_floor() else states.JUMP
