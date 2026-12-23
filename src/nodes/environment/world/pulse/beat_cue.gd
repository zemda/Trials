class_name BeatCue
extends SoundCue

@export var key: StringName


func _ready() -> void:
	Heartbeat.of(self).beat.connect(func() -> void: say(key))
