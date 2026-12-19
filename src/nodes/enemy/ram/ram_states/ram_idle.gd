class_name RamIdle
extends FSMState

const RETRY_TICKS := 90
const WATCH_HEIGHT := 96.0

var _patrol_direction := 1
var _retry := 0


func _enter() -> void:
	host.velocity.x = 0.0
	if host.one_way and not host.away_from_home():
		host.facing = host.start_facing
	_patrol_direction = host.facing


func update(delta: float) -> void:
	host.advance(delta)
	if _retry > 0:
		_retry -= 1
	if not host.is_on_floor():
		host.velocity.x = 0.0
		return
	if host.patrol_distance > 0.0 and not host.away_from_home():
		_patrol(delta)
		return
	host.velocity.x = 0.0
	_watch()


func _patrol(delta: float) -> void:
	var x: float = host.global_position.x
	if x >= host.home.x + host.patrol_distance:
		_patrol_direction = -1
	elif x <= host.home.x - host.patrol_distance:
		_patrol_direction = 1
	var step: float = host.move_speed * delta
	if host.wall_ahead(_patrol_direction) or host.ledge_stop(_patrol_direction, step + 2.0) < INF:
		_patrol_direction = -_patrol_direction
	host.velocity.x = _patrol_direction * host.move_speed
	host.facing = _patrol_direction


func _watch() -> void:
	var player: Player = host.target()
	if player == null or not host.sees_behind:
		return
	var offset: Vector2 = player.global_position - host.global_position
	if absf(offset.x) > Ram.HALF_WIDTH and absf(offset.x) <= host.sight_range and absf(offset.y) <= WATCH_HEIGHT:
		host.facing = 1 if offset.x > 0.0 else -1


func _transition() -> int:
	if not host.is_on_floor():
		return states.NONE
	if host.sees_target():
		return states.WINDUP
	if _retry == 0 and host.away_from_home():
		_retry = RETRY_TICKS
		return states.RETURN
	return states.NONE
