class_name StoneGrind
extends AudioStreamPlayer2D
## Stone grinds as long as it moves and is still in the tick he turns round, only a knock is left.

## px per s below which nothing is heard
const CREEPS := 6.0

## px per s at which it is at its loudest
@export var loudest_at := 116.0
@export var loudness := 0.7

var _fed := false

@onready var _knock: AudioStreamPlayer2D = $Knock


func _enter_tree() -> void:
	# after everybody who follows with it
	process_physics_priority = 10


## whoever is stopped because he is dead does not feed it any more
func _physics_process(_delta: float) -> void:
	if playing and not _fed:
		stop()
	_fed = false


func follow(pace: float) -> void:
	_fed = true
	var moves := absf(pace) > CREEPS
	if moves:
		volume_linear = loudness * clampf(absf(pace) / loudest_at, 0.2, 1.0)
	if moves == playing:
		return
	if moves:
		play(randf() * stream.get_length())
	else:
		stop()
		_knock.play()


func hush() -> void:
	stop()
	_knock.stop()
