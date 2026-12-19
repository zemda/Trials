extends PlayerState

var direction := Vector2.RIGHT
var _speed := 0.0
var _ticks_left := 0


func _enter() -> void:
	var data: PlayerMovementData = player.movement_data
	player.abilities.use_dash()
	direction = _aim()
	_speed = data.dash_distance / data.dash_duration
	_ticks_left = maxi(roundi(data.dash_duration * Engine.physics_ticks_per_second), 1)
	player.velocity = direction * _speed
	if direction.x != 0.0:
		player.update_sprite_flip(direction.x)
	player.animated_sprite_2d.play("dash")


func update(_delta: float) -> void:
	_ticks_left -= 1
	if Input.is_action_just_pressed("grapple") and player.can_grapple():
		_ticks_left = 0
	player.velocity = direction * _speed
	if _ticks_left <= 0:
		player.velocity *= player.movement_data.dash_end_momentum
	player.props.push()


func _transition() -> int:
	if player.is_hooked():
		return states.GRAPPLING
	if player.wants_to_grab_rope():
		return states.SWINGING
	var ability: int = player.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if _ticks_left > 0:
		return states.NONE
	if player.is_on_floor():
		return landed_state()
	if player.abilities.wants_glide():
		return states.GLIDE
	return states.JUMP


func _aim() -> Vector2:
	var aim := Vector2(signf(input_axis()), signf(Input.get_axis("move_up", "move_down")))
	if aim == Vector2.ZERO:
		aim.x = -1.0 if player.animated_sprite_2d.flip_h else 1.0
	return aim.normalized()
