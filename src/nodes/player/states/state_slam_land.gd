extends PlayerState

var _ticks := 0
var _lag_ticks := 0


func _enter() -> void:
	_ticks = 0
	_lag_ticks = maxi(roundi(player.movement_data.slam_land_lag * Engine.physics_ticks_per_second), 1)
	player.velocity = Vector2.ZERO


func update(delta: float) -> void:
	_ticks += 1
	# a tick late on purpose, a spring under the feet launches the player instead
	if _ticks == 1:
		SlamShockwave.strike(player)
	player.velocity.x = 0.0
	apply_gravity(delta)


func _transition() -> int:
	if player.is_hooked():
		return states.GRAPPLING
	if player.wants_to_grab_rope():
		return states.SWINGING
	if _ticks > 0 and not player.is_on_floor():
		return states.JUMP
	if _ticks < _lag_ticks:
		return states.NONE
	return landed_state()
