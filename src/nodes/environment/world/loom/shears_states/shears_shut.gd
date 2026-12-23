extends TrapState

@onready var shears: Shears = owner


func _enter() -> void:
	pose()
	shears.cue.say(&"shut")
	shears.shut.emit()


func pose() -> void:
	shears.pose_blades(1.0, 1.0)


func is_lethal() -> bool:
	return true


func _transition() -> int:
	if ticks < roundi(shears.hold * Engine.physics_ticks_per_second):
		return states.NONE
	return states.CLOSING if shears.has_him() else states.IDLE
