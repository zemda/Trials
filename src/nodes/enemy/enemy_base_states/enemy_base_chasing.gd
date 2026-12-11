class_name EnemyChasing
extends EnemyMove


func _enter() -> void:
	_path_recalculation_timer = _path_recalculation_interval


func _exit() -> void:
	_clear_path()


func update(delta: float) -> void:
	follow_route(delta)

	host.handle_shooting()

	_path_recalculation_timer += delta
	var mid_air: bool = not host.is_on_floor()

	if host._player_visible:
		var distance_to_player = host.global_position.distance_to(host._player.global_position)
		if distance_to_player > chasing_threshold:
			_chase(host._player.global_position, mid_air)
		elif not mid_air:
			_clear_path()
	elif host._player_behind_wall:
		var distance_to_player = host.global_position.distance_to(host._player.global_position)
		if distance_to_player <= host._player_chasing_distance:
			_chase(host._player.global_position, mid_air)
		else:
			_chase_last_known_position(mid_air)
	else:
		_chase_last_known_position(mid_air)


func _transition() -> int:
	if not host._player_visible and not host._player_behind_wall and \
	   not is_navigating() and host.is_on_floor():
		return states.IDLE

	return states.NONE


## Heads for target, replanning on a timer and only when its cell changed.
## Unreachable targets still give a route to the closest reachable cell.
func _chase(target: Vector2, mid_air: bool) -> void:
	if mid_air or _path_recalculation_timer < _path_recalculation_interval:
		return
	_path_recalculation_timer = 0.0
	update_destination(target, true)


## Walks to where the player was last seen; forgets it once there (or once no
## route gets any closer).
func _chase_last_known_position(mid_air: bool) -> void:
	var last_known: Vector2 = host._player_last_known_position
	if last_known == NO_TARGET or mid_air:
		return
	if _destination == last_known:
		if not is_navigating():
			host._player_last_known_position = NO_TARGET
		return
	if not move_to(last_known, true):
		host._player_last_known_position = NO_TARGET
