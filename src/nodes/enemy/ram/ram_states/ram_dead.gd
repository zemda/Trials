class_name RamDead
extends FSMState

const SOLID_TICKS := 3
const VANISH_TICKS := 45

var ticks := 0


func _enter() -> void:
	ticks = 0
	host.velocity.x = 0.0
	host.remove_from_group(Ram.GROUP)


func move(delta: float) -> void:
	host.velocity.x = 0.0
	host.apply_gravity(delta)
	host.move_and_slide()


func update(_delta: float) -> void:
	ticks += 1
	if ticks == SOLID_TICKS:
		host.set_back_solid(false)
	if ticks >= VANISH_TICKS:
		host.queue_free()


func progress() -> float:
	return clampf(float(ticks) / VANISH_TICKS, 0.0, 1.0)
