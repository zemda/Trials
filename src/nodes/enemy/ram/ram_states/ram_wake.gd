class_name RamWake
extends FSMState

const WAKE_TICKS := 27

var ticks := 0


func _enter() -> void:
	ticks = 0


func update(delta: float) -> void:
	host.advance(delta)
	ticks += 1
	if host.is_on_floor():
		host.velocity.x = 0.0


func progress() -> float:
	return clampf(float(ticks) / WAKE_TICKS, 0.0, 1.0)


func _transition() -> int:
	return states.IDLE if ticks >= WAKE_TICKS else states.NONE
