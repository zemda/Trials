class_name TossedOnBeat
extends AnimationPlayer


func _ready() -> void:
	Heartbeat.of(self).beat.connect(_toss)


func _toss() -> void:
	stop()
	play(&"toss")
