class_name RamSkid
extends FSMState

const SETTLE_TICKS := 24
const CRASH_SPEED := 140.0

var speed := 0.0
var settle := 0
var at_ledge := false
var crashed := false


func _enter() -> void:
	speed = absf(host.velocity.x)
	settle = 0
	crashed = false
	at_ledge = host.brake_x < INF


func update(delta: float) -> void:
	var direction: int = host.charge_direction
	if host.is_on_floor() and speed > 0.0:
		speed = maxf(speed - Ram.SKID_DECEL * delta, 0.0)
		if not host.fly_off:
			if host.brake_x == INF:
				var found: float = host.ledge_stop(direction, host.stopping_distance(speed) + speed * delta + 2.0)
				if found < INF:
					host.brake_x = found
					at_ledge = true
			if host.brake_x < INF:
				var remaining := maxf((host.brake_x - host.global_position.x) * direction, 0.0)
				speed = minf(speed, minf(sqrt(2.0 * Ram.SKID_DECEL * remaining), remaining / delta))
	host.velocity.x = direction * speed
	host.advance(delta)
	if host.wall_ahead(direction):
		if speed > CRASH_SPEED:
			crashed = true
			host.crash()
		speed = 0.0
	if speed <= 0.0:
		settle += 1


func progress() -> float:
	return clampf(float(settle) / SETTLE_TICKS, 0.0, 1.0)


func _transition() -> int:
	if crashed:
		return states.STUN
	return states.IDLE if settle >= SETTLE_TICKS else states.NONE
