class_name PlaysOnBeat
extends AnimationPlayer
## plays its "beat" from the start each time its heart beats

const BEAT := &"beat"
const REST := &"RESET"

## none: the nearest one
@export var heart: Heartbeat


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	if heart == null:
		heart = Heartbeat.of(self)
	heart.beat.connect(_on_beat)


func reset() -> void:
	play(REST)
	advance(0.0)


func _on_beat() -> void:
	stop()
	play(BEAT)
