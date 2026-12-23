class_name HallDust
extends CPUParticles2D

@export var hours: HallHours


func _ready() -> void:
	hours.struck.connect(restart)
