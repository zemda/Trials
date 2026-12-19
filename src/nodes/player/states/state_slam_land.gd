extends FSMState

var _ticks := 0
var _lag_ticks := 0


func _enter() -> void:
	_ticks = 0
	_lag_ticks = maxi(roundi(host.movement_data.slam_land_lag * Engine.physics_ticks_per_second), 1)
	host.velocity = Vector2.ZERO


func update(delta: float) -> void:
	_ticks += 1
	# a tick late on purpose, a spring under the feet launches the player instead
	if _ticks == 1:
		SlamShockwave.strike(host)
	host.velocity.x = 0.0
	host.apply_gravity(delta)


func _transition() -> int:
	if host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	if host.wants_to_grab_rope():
		return states.SWINGING
	if _ticks > 0 and not host.is_on_floor():
		return states.JUMP
	if _ticks < _lag_ticks:
		return states.NONE
	return states.RUN if Input.get_axis("move_left", "move_right") != 0.0 else states.IDLE
