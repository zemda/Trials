class_name FallWind
extends SoundLoop

const RUSHES := 40.0

@export var puppet: TurnedPuppet


func _physics_process(delta: float) -> void:
	var rises := (global_position.y - puppet.global_position.y) / delta
	global_position = puppet.global_position
	turn(puppet.house.is_turned and rises > RUSHES and rises < full_speed * 3.0)
