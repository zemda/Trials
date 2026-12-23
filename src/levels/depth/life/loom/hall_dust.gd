class_name HallDust
extends CPUParticles2D
## What a blow of the great beam shakes out of the timber.

@export var hours: HallHours


func _ready() -> void:
	hours.struck.connect(restart)
