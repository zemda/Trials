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
	return states.IDLE if ticks >= roundi(shears.hold * Engine.physics_ticks_per_second) else states.NONE
