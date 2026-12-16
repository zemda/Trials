class_name RamStun
extends FSMState

var ticks := 0


func _enter() -> void:
	ticks = 0
	host.velocity.x = 0.0
	host.announce_stun()


func update(_delta: float) -> void:
	ticks += 1
	if host.is_on_floor():
		host.velocity.x = 0.0


func remaining() -> float:
	return clampf(1.0 - float(ticks) / host.stun_ticks(), 0.0, 1.0)


func _transition() -> int:
	return states.WAKE if ticks >= host.stun_ticks() else states.NONE
