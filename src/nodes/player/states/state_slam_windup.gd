extends FSMState

var _ticks_left := 0


func _enter() -> void:
	host.abilities.use_slam()
	_ticks_left = roundi(host.movement_data.slam_windup * Engine.physics_ticks_per_second)
	host.velocity = Vector2.ZERO
	host.animated_sprite_2d.play("slam")


func update(_delta: float) -> void:
	_ticks_left -= 1
	host.velocity = Vector2.ZERO


func _transition() -> int:
	if host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	if host.wants_to_grab_rope():
		return states.SWINGING
	return states.SLAM if _ticks_left <= 0 else states.NONE
