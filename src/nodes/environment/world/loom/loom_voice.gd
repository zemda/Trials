class_name LoomVoice
extends SoundCue
## the loom itself: its clack is as near wherever he stands, its works and its music go as long as it runs

const HALVES: Array[StringName] = [&"clack_a", &"clack_b"]

@onready var _works: SoundLoop = $Works
@onready var _music: LoomMusic = $Music


## s since it began, below 0 it stands still
func run(seconds: float, delta: float) -> void:
	var player := GameManager.get_player()
	if is_instance_valid(player):
		global_position = player.global_position
	_works.turn(seconds >= 0.0)
	_music.follow(seconds, delta)


func strike(half: int) -> void:
	say(HALVES[half])
