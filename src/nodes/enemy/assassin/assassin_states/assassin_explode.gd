extends FSMState


const FUSE_SWELL: float = 0.3
const FUSE_TINT: Color = Color(1.0, 0.25, 0.15)

var _explosion_animation_started: bool = false
var _fuse_elapsed: float = 0.0
var _flash_phase: float = 0.0
var _sprite_base_scale: Vector2 = Vector2.ONE


func _enter() -> void:
	_explosion_animation_started = false
	_fuse_elapsed = 0.0
	_flash_phase = 0.0
	_sprite_base_scale = host.get_node("Sprite2D").scale
	host.velocity = Vector2.ZERO


func update(delta: float) -> void:
	if _explosion_animation_started:
		return
	_fuse_elapsed += delta
	if _fuse_elapsed >= host.fuse_time:
		_explode()
	else:
		_burn_fuse(delta)


func _burn_fuse(delta: float) -> void:
	var progress: float = _fuse_elapsed / host.fuse_time
	_flash_phase += delta * lerpf(8.0, 40.0, progress)
	var sprite: Node2D = host.get_node("Sprite2D")
	var flash := 1.0 if fmod(_flash_phase, 1.0) < 0.5 else 0.0
	sprite.modulate = Color.WHITE.lerp(FUSE_TINT, flash)
	sprite.scale = _sprite_base_scale * (1.0 + FUSE_SWELL * progress)


func _transition() -> int:
	return states.NONE


func _break_blocks() -> void:
	for block in host.get_tree().get_nodes_in_group("cracked_blocks"):
		if block.breaks_from_blast and block.global_position.distance_to(host.global_position) <= host.blast_radius:
			block.break_block()
	for target in host.get_tree().get_nodes_in_group("switch_targets"):
		if target.global_position.distance_to(host.global_position) <= host.blast_radius:
			target.hit(&"blast")


func _explode() -> void:
	if not host.explo_sound.is_playing():
		host.explo_sound.play()
	_explosion_animation_started = true
	
	var direction_vector = host._player.global_position - host.global_position
	var knockback_direction: Vector2
	
	if direction_vector.length_squared() < 0.001:
		knockback_direction = Vector2(0, -1) 
	else:
		knockback_direction = direction_vector.normalized()
		knockback_direction.y -= 0.5
		knockback_direction = knockback_direction.normalized()
	
	var knockback_force = 100.0
	
	# Decided now, not when the fuse was lit: getting out in time is the counterplay.
	if direction_vector.length() <= host.blast_radius:
		host._player.knockback(knockback_direction, knockback_force, true)
	_break_blocks()
	_shake_camera(direction_vector.length())
	
	# The swell is tweened every frame, so it is drawn as it is.
	host.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var tween = host.create_tween()
	tween.tween_property(host, "scale", Vector2(1.8, 1.8), 0.2)
	tween.tween_property(host, "scale", Vector2(0.1, 0.1), 0.1)
	tween.tween_callback(host.queue_free)


func _shake_camera(distance: float) -> void:
	const SHAKE_RANGE: float = 300.0
	if distance >= SHAKE_RANGE:
		return
	var camera = host._player.get_node_or_null("Camera2D")
	if camera and camera.has_method("shake"):
		camera.shake(7.0 * (1.0 - distance / SHAKE_RANGE), 0.3)
