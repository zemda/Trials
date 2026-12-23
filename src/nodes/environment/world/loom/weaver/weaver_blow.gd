class_name WeaverBlow
extends CPUParticles2D
## Splinters and a thud where a leg goes through the timber.

@onready var _cue: SoundCue = $Cue


func strike(at: Vector2) -> void:
	position = at
	reset_physics_interpolation()
	restart()
	_cue.say(&"stab")


## the leg goes up over that spot
func threaten(at: Vector2) -> void:
	_cue.say_at((get_parent() as Node2D).to_global(at), &"leg_up")
