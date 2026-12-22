extends FSMState

## how far it was from home when it turned back
var _way := 0.0


func _enter() -> void:
	_way = host.global_position.distance_to(host.home)
	host.collision_mask = 0


func update(delta: float) -> void:
	var to_home: Vector2 = host.home - host.global_position
	var step: float = host.return_speed * delta
	if to_home.length() <= step:
		host.global_position = host.home
	else:
		host.global_position += to_home.normalized() * step


func _transition() -> int:
	if host.global_position.distance_to(host.home) < 0.01:
		return states.HOVER
	return states.NONE


func _exit() -> void:
	host.collision_mask = host.WORLD_MASK
	host.cooldown_left = host.attack_cooldown


func progress() -> float:
	return clampf(1.0 - host.global_position.distance_to(host.home) / maxf(_way, 0.01), 0.0, 1.0)
