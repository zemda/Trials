extends FSMState

var _elapsed := 0.0
var _gave_up := false


func _enter() -> void:
	_elapsed = 0.0
	_gave_up = false
	host.velocity = Vector2.ZERO
	host.aim_locked = false
	host.aim_time_left = host.telegraph_time
	_aim_at_player()


func update(delta: float) -> void:
	_elapsed += delta
	host.aim_time_left = maxf(host.telegraph_time - _elapsed, 0.0)
	if not host.aim_locked and host.aim_time_left <= host.lock_time:
		host.aim_locked = true
	if not host.aim_locked:
		var target: Player = host.get_target()
		if target == null or not _in_reach(target):
			_gave_up = true
			return
		_aim_at_player()
	host.aim_line.show_line(host.global_position, host.dash_end(host.aim_direction), host.aim_locked)


func _transition() -> int:
	if _gave_up:
		return states.HOVER
	if host.aim_locked and host.aim_time_left <= 0.0:
		return states.DASH
	return states.NONE


func _exit() -> void:
	host.aim_line.clear()
	if _gave_up:
		host.cooldown_left = host.GIVE_UP_COOLDOWN
		host.aim_locked = false


func progress() -> float:
	return clampf(_elapsed / maxf(host.telegraph_time, 0.01), 0.0, 1.0)


func _in_reach(target: Player) -> bool:
	var distance: float = host.global_position.distance_to(host.target_point(target))
	return distance <= host.sight_range * host.GIVE_UP_FACTOR and host.can_see(target)


func _aim_at_player() -> void:
	var target: Player = host.get_target()
	if target == null:
		return
	var to_target: Vector2 = host.target_point(target) - host.global_position
	if to_target.length() > 0.001:
		host.aim_direction = to_target.normalized()
