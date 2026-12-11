extends FSMState
## A straight line along the locked direction. Ends at a wall, at dash_distance,
## or on the player.

var _travelled := 0.0
var _done := false


func _enter() -> void:
	_travelled = 0.0
	_done = false
	host.hit_player = false
	host.sprite.modulate = Color.WHITE
	host.set_frame(2)
	host.face(host.aim_direction.x)


func update(delta: float) -> void:
	var step: float = minf(host.dash_speed * delta, host.dash_distance - _travelled)
	var motion: Vector2 = host.aim_direction * step
	var start: Vector2 = host.global_position
	var collision: KinematicCollision2D = host.move_and_collide(motion)
	var moved: float = start.distance_to(host.global_position)
	_travelled += moved
	host.velocity = host.aim_direction * host.dash_speed
	host.overlay.add_trail(delta)

	# At 30 ticks a step is longer than the player is wide, so the swept line is
	# checked too and not only where the Wisp ended up.
	if _touches_player(start, host.global_position):
		_hit()
	if collision != null or _travelled >= host.dash_distance - 0.001:
		_done = true


func _transition() -> int:
	return states.RECOVER if _done else states.NONE


func _exit() -> void:
	host.velocity = Vector2.ZERO


func _touches_player(from: Vector2, to: Vector2) -> bool:
	var target: Player = host.get_target()
	if target == null:
		return false
	for body in host.hit_area.get_overlapping_bodies():
		if body == target:
			return true
	var query := PhysicsRayQueryParameters2D.create(from, to, host.PLAYER_MASK)
	return not host.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _hit() -> void:
	var target: Player = host.get_target()
	if target == null or host.hit_player:
		return
	host.hit_player = true
	# A shove along the dash with a little lift, so it is a clean push and can
	# be used to get somewhere.
	var push: Vector2 = (host.aim_direction + Vector2(0.0, -0.35)).normalized()
	target.knockback(push, host.knockback_force)
	var camera := target.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(2.5, 0.15)
	_done = true
