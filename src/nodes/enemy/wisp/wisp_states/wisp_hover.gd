extends FSMState
## Waits at home, bobbing, until it sees the player.

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.velocity = Vector2.ZERO
	host.aim_locked = false
	host.sprite.modulate = Color.WHITE
	host.overlay.queue_redraw()


func update(delta: float) -> void:
	_time += delta
	host.global_position = host.home + Vector2(0.0, sin(_time * TAU / host.bob_period) * host.bob_height)
	# Flap slowly, a calm two-beat.
	host.set_frame(int(_time / 0.45) % 2)
	var target: Player = host.get_target()
	if target != null:
		host.face(target.global_position.x - host.global_position.x)


func _transition() -> int:
	if host.cooldown_left > 0.0:
		return states.NONE
	var target: Player = host.get_target()
	if target == null:
		return states.NONE
	if host.global_position.distance_to(host.target_point(target)) > host.sight_range:
		return states.NONE
	if not host.can_see(target):
		return states.NONE
	return states.AIM
