class_name PlayerState
extends FSMState

var player: Player:
	get:
		return host as Player


static func input_axis() -> float:
	return Input.get_axis("move_left", "move_right")


func apply_gravity(delta: float) -> void:
	if player.is_on_floor():
		return
	if player.is_attached_to_rope:
		player.velocity += player.get_gravity() * delta * player.movement_data.gravity_scale * 0.3
	else:
		player.velocity += player.get_gravity() * delta * player.movement_data.gravity_scale


func run(axis: float, delta: float) -> void:
	if player.is_on_floor() and axis != 0.0:
		var data := player.movement_data
		player.velocity.x = move_toward(player.velocity.x, data.speed * axis, data.acceleration * delta)


func steer_in_air(axis: float, delta: float) -> void:
	if not player.is_on_floor() and axis != 0.0:
		var data := player.movement_data
		player.velocity.x = move_toward(player.velocity.x, data.speed * axis, data.air_acceleration * delta)


func apply_friction(axis: float, delta: float) -> void:
	if axis == 0.0 and player.is_on_floor():
		player.velocity.x = move_toward(player.velocity.x, 0, player.movement_data.friction * delta)


func apply_air_resistance(axis: float, delta: float) -> void:
	if axis == 0.0 and not player.is_on_floor():
		player.velocity.x = move_toward(player.velocity.x, 0, player.movement_data.air_resistance * delta)


func landed_state() -> int:
	return states.RUN if input_axis() != 0.0 else states.IDLE
