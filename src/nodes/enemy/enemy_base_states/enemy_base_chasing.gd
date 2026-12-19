class_name EnemyChasing
extends EnemyMove

const REPLAN_INTERVAL := 0.5

@export_range(1.00, 1000.0) var chasing_threshold: float = 130

var _replan_timer: float = 0.0


func _enter() -> void:
	_replan_timer = REPLAN_INTERVAL


func _exit() -> void:
	_clear_path()


func update(delta: float) -> void:
	follow_route(delta)
	if host.weapon != null:
		host.weapon.try_fire()
	_replan_timer += delta
	var mid_air: bool = not host.is_on_floor()
	var vision: PlayerVision = host.vision
	if vision.sees_player:
		if vision.player_distance() > chasing_threshold:
			_chase(vision.player_position, mid_air)
		elif not mid_air:
			_clear_path()
	elif vision.player_behind_wall:
		_chase(vision.player_position, mid_air)
	else:
		_chase_last_known(mid_air)


func _transition() -> int:
	if not host.vision.notices_player() and not is_navigating() and host.is_on_floor():
		return states.IDLE
	return states.NONE


func _chase(target: Vector2, mid_air: bool) -> void:
	if mid_air or _replan_timer < REPLAN_INTERVAL:
		return
	_replan_timer = 0.0
	update_destination(target, true)


func _chase_last_known(mid_air: bool) -> void:
	var vision: PlayerVision = host.vision
	if not vision.has_last_known or mid_air:
		return
	if _destination == vision.last_known:
		if not is_navigating():
			vision.forget_last_known()
		return
	if not move_to(vision.last_known, true):
		vision.forget_last_known()
