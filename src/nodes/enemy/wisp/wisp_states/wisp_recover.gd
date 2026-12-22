extends FSMState

var _elapsed := 0.0
var _start_velocity := Vector2.ZERO


func _enter() -> void:
	_elapsed = 0.0
	_start_velocity = host.aim_direction * host.dash_speed * 0.25
	host.aim_locked = false


func update(delta: float) -> void:
	_elapsed += delta
	var left := clampf(1.0 - _elapsed / maxf(host.recover_time, 0.01), 0.0, 1.0)
	host.velocity = _start_velocity * left * left
	host.move_and_collide(host.velocity * delta)


func _transition() -> int:
	return states.RETURN if _elapsed >= host.recover_time else states.NONE


func progress() -> float:
	return clampf(_elapsed / maxf(host.recover_time, 0.01), 0.0, 1.0)
