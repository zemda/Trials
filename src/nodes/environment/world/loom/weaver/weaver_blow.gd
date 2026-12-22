class_name WeaverBlow
extends CPUParticles2D
## Splinters and a thud where a leg goes through the timber.

@onready var _thud: AudioStreamPlayer2D = $Thud


func strike(at: Vector2) -> void:
	position = at
	reset_physics_interpolation()
	restart()
	_thud.play()
