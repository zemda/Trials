extends FSMState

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
	if collision != null and collision.get_collider().is_in_group("switch_targets"):
		collision.get_collider().hit(&"dash")
	var moved: float = start.distance_to(host.global_position)
	_travelled += moved
	host.velocity = host.aim_direction * host.dash_speed
	host.overlay.add_trail(delta)

	if _touches_player(start, host.global_position):
		_hit()
	if collision != null and collision.get_collider() is CrackedBlock:
		_break_blocks(collision.get_collider())
	if collision != null or _travelled >= host.dash_distance - 0.001:
		_done = true


func _break_blocks(first: CrackedBlock) -> void:
	if not first.breaks_from_dash:
		return
	var remaining: float = host.dash_distance - _travelled
	var reach := remaining + CrackedBlock.SIZE
	var candidates: Array = []
	for block in host.get_tree().get_nodes_in_group("cracked_blocks"):
		if not block.breaks_from_dash:
			continue
		var offset: Vector2 = block.global_position - host.global_position
		var along: float = offset.dot(host.aim_direction)
		var across: float = absf(offset.cross(host.aim_direction))
		if along > 0.0 and along <= reach and across <= CrackedBlock.SIZE / 2.0 + 5.0:
			candidates.append([along, block])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(candidates.size(), host.breaks_blocks):
		candidates[i][1].break_block()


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
	var push: Vector2 = (host.aim_direction + Vector2(0.0, -0.35)).normalized()
	target.knockback(push, host.knockback_force)
	var camera := target.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(2.5, 0.15)
	_done = true
