class_name RamCharge
extends FSMState

enum Ending { NONE, WALL, BRAKE }

const SLOWEST := 60.0

var speed := 0.0
var travelled := 0.0
var ticks := 0
var ending := Ending.NONE
var hit := false

var _columns_left := 0
var _top_speed := 0.0
var _last_column := 0
var _fall_from := INF


func _enter() -> void:
	speed = 0.0
	travelled = 0.0
	ticks = 0
	ending = Ending.NONE
	hit = false
	_columns_left = host.breaks_blocks
	_top_speed = host.charge_speed
	_last_column = -2147483648
	_fall_from = INF
	host.brake_x = INF
	host.announce_charge()


func _exit() -> void:
	host.clear_exceptions()


func move(delta: float) -> void:
	ticks += 1
	var direction: int = host.charge_direction
	var on_floor: bool = host.is_on_floor()
	if on_floor:
		if _fall_from < INF and host.global_position.y - _fall_from > Ram.EDGE_DEPTH + 4.0:
			ending = Ending.BRAKE
		_fall_from = INF
		speed = minf(speed + host.charge_accel * delta, _top_speed)
		if travelled >= host.charge_distance or _top_speed < SLOWEST:
			ending = Ending.BRAKE
		elif not host.fly_off:
			var stop: float = host.ledge_stop(direction, host.stopping_distance(speed) + speed * delta + 2.0)
			if stop < INF:
				host.brake_x = stop
				ending = Ending.BRAKE
	elif _fall_from == INF:
		_fall_from = host.global_position.y
	var smashed: Vector2i = host.smash_ahead(direction, speed * delta, _columns_left, _last_column)
	if smashed.x > 0:
		_columns_left -= smashed.x
		var kept := pow(1.0 - host.block_slowdown, smashed.x)
		speed *= kept
		_top_speed *= kept
	_last_column = smashed.y
	host.velocity.x = direction * speed
	host.apply_gravity(delta)
	var before: float = host.global_position.x
	host.move_and_slide()
	travelled += absf(host.global_position.x - before)
	if host.wall_ahead(direction):
		ending = Ending.WALL
		host.crash()
	var player: Player = host.target()
	if not hit and player != null and host.touches_with_head(player):
		hit = true
		host.strike(player)


func _transition() -> int:
	match ending:
		Ending.WALL:
			return states.STUN
		Ending.BRAKE:
			return states.SKID
	return states.NONE
