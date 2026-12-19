extends PlayerState

var _ticks_left := 0


func _enter() -> void:
	player.abilities.use_slam()
	_ticks_left = roundi(player.movement_data.slam_windup * Engine.physics_ticks_per_second)
	player.velocity = Vector2.ZERO
	player.animated_sprite_2d.play("slam")


func update(_delta: float) -> void:
	_ticks_left -= 1
	player.velocity = Vector2.ZERO


func _transition() -> int:
	if player.is_hooked():
		return states.GRAPPLING
	if player.wants_to_grab_rope():
		return states.SWINGING
	return states.SLAM if _ticks_left <= 0 else states.NONE
