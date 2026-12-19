extends FSMState

var direction := Vector2.RIGHT
var _speed := 0.0
var _ticks_left := 0


func _enter() -> void:
	var data: PlayerMovementData = host.movement_data
	host.abilities.use_dash()
	direction = _aim()
	_speed = data.dash_distance / data.dash_duration
	_ticks_left = maxi(roundi(data.dash_duration * Engine.physics_ticks_per_second), 1)
	host.velocity = direction * _speed
	if direction.x != 0.0:
		host.update_sprite_flip(direction.x)
	host.animated_sprite_2d.play("dash")


func update(_delta: float) -> void:
	_ticks_left -= 1
	if Input.is_action_just_pressed("grapple") and host.can_grapple():
		_ticks_left = 0
	host.velocity = direction * _speed
	if _ticks_left <= 0:
		host.velocity *= host.movement_data.dash_end_momentum
	host.handle_downward_cast()


func _transition() -> int:
	if host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	if host.wants_to_grab_rope():
		return states.SWINGING
	var ability: int = host.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if _ticks_left > 0:
		return states.NONE
	if host.is_on_floor():
		return states.RUN if Input.get_axis("move_left", "move_right") != 0.0 else states.IDLE
	if host.abilities.wants_glide():
		return states.GLIDE
	return states.JUMP


func _aim() -> Vector2:
	var aim := Vector2(signf(Input.get_axis("move_left", "move_right")), signf(Input.get_axis("move_up", "move_down")))
	if aim == Vector2.ZERO:
		aim.x = -1.0 if host.animated_sprite_2d.flip_h else 1.0
	return aim.normalized()
