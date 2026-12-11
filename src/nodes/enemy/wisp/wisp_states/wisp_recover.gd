extends FSMState
## Spent after a dash: drifts to a stop, dim, harmless.

var _elapsed := 0.0
var _start_velocity := Vector2.ZERO


func _enter() -> void:
	_elapsed = 0.0
	_start_velocity = host.aim_direction * host.dash_speed * 0.25
	host.aim_locked = false
	host.sprite.modulate = Color(0.45, 0.45, 0.5)
	host.set_frame(1)
	host.overlay.queue_redraw()


func update(delta: float) -> void:
	_elapsed += delta
	var left := clampf(1.0 - _elapsed / host.recover_time, 0.0, 1.0)
	host.velocity = _start_velocity * left * left
	host.move_and_collide(host.velocity * delta)
	host.set_frame(1)


func _transition() -> int:
	return states.RETURN if _elapsed >= host.recover_time else states.NONE
