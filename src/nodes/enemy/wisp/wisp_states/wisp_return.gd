extends FSMState
## Flies home, dim and harmless, then hovers again.

var _elapsed := 0.0


func _enter() -> void:
	_elapsed = 0.0
	host.sprite.modulate = Color(0.55, 0.55, 0.6)
	# Passes through tiles on the way: a Wisp that was pushed into a corner or
	# lost its straight way home must not get stuck. It cannot hurt anyone now.
	host.collision_mask = 0


func update(delta: float) -> void:
	_elapsed += delta
	var to_home: Vector2 = host.home - host.global_position
	var step: float = host.return_speed * delta
	if to_home.length() <= step:
		host.global_position = host.home
	else:
		host.global_position += to_home.normalized() * step
	host.face(to_home.x)
	host.set_frame(int(_elapsed / 0.35) % 2)


func _transition() -> int:
	if host.global_position.distance_to(host.home) < 0.01:
		return states.HOVER
	return states.NONE


func _exit() -> void:
	host.collision_mask = host.WORLD_MASK
	host.cooldown_left = host.attack_cooldown
