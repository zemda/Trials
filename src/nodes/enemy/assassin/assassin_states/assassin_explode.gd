class_name AssassinExplode
extends FSMState

const KNOCKBACK_FORCE: float = 100.0
const SHAKE_RANGE: float = 300.0

var detonated := false

var _fuse_elapsed: float = 0.0


func _enter() -> void:
	detonated = false
	_fuse_elapsed = 0.0
	host.velocity = Vector2.ZERO


func update(delta: float) -> void:
	if detonated:
		return
	_fuse_elapsed += delta
	if _fuse_elapsed >= host.fuse_time:
		_detonate()


func progress() -> float:
	return minf(_fuse_elapsed / host.fuse_time, 1.0) if host.fuse_time > 0.0 else 1.0


func _detonate() -> void:
	detonated = true
	if not host.explo_sound.is_playing():
		host.explo_sound.play()
	var player: Player = host.get_player()
	var offset := Vector2.INF
	# who is thrown is decided now, getting out during the fuse is the counterplay
	if player != null:
		offset = player.global_position - host.global_position
		if offset.length() <= host.blast_radius:
			player.knockback(_knockback_direction(offset), KNOCKBACK_FORCE, true)
	_break_blocks()
	if player != null:
		_shake_camera(player, offset.length())
	var tween: Tween = host.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(host, "scale", Vector2(1.8, 1.8), 0.2)
	tween.tween_property(host, "scale", Vector2(0.1, 0.1), 0.1)
	tween.tween_callback(host.queue_free)


func _knockback_direction(offset: Vector2) -> Vector2:
	if offset.length_squared() < 0.001:
		return Vector2.UP
	return (offset.normalized() + Vector2(0.0, -0.5)).normalized()


func _break_blocks() -> void:
	for block in host.get_tree().get_nodes_in_group("cracked_blocks"):
		if block.breaks_from_blast and block.global_position.distance_to(host.global_position) <= host.blast_radius:
			block.break_block()
	for target in host.get_tree().get_nodes_in_group("switch_targets"):
		if target.global_position.distance_to(host.global_position) <= host.blast_radius:
			target.hit(&"blast")


func _shake_camera(player: Player, distance: float) -> void:
	if distance >= SHAKE_RANGE:
		return
	var camera := player.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(7.0 * (1.0 - distance / SHAKE_RANGE), 0.3)
