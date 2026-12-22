class_name BeatCue
extends SoundCue
## says the same thing on every beat of its heart

@export var key: StringName


func _ready() -> void:
	Heartbeat.of(self).beat.connect(func() -> void: say(key))
