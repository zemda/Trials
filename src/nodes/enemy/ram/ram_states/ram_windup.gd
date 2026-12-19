class_name RamWindup
extends FSMState

var ticks := 0


func _enter() -> void:
	ticks = 0
	host.aim_at(host.target())
	host.velocity.x = 0.0


func update(delta: float) -> void:
	host.advance(delta)
	ticks += 1
	if host.is_on_floor():
		host.velocity.x = 0.0


func progress() -> float:
	return clampf(float(ticks) / host.windup_ticks(), 0.0, 1.0)


func _transition() -> int:
	return states.CHARGE if ticks >= host.windup_ticks() else states.NONE
