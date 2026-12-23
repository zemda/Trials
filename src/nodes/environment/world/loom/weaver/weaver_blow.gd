class_name WeaverBlow
extends CPUParticles2D

@onready var _cue: SoundCue = $Cue


func strike(at: Vector2) -> void:
	position = at
	reset_physics_interpolation()
	restart()
	_cue.say(&"stab")


func threaten(at: Vector2) -> void:
	_cue.say_at((get_parent() as Node2D).to_global(at), &"leg_up")
