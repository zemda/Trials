class_name LoomVoice
extends SoundCue

const HALVES: Array[StringName] = [&"clack_a", &"clack_b"]

@onready var _works: SoundLoop = $Works
@onready var _music: LoomMusic = $Music


func run(seconds: float, delta: float) -> void:
	var player := GameManager.get_player()
	if is_instance_valid(player):
		global_position = player.global_position
	_works.turn(seconds >= 0.0)
	_music.follow(seconds, delta)


func strike(half: int) -> void:
	say(HALVES[half])
