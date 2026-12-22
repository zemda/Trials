class_name TossedOnBeat
extends AnimationPlayer
## something light on a soft patch, every beat throws it up


func _ready() -> void:
	Heartbeat.of(self).beat.connect(_toss)


func _toss() -> void:
	stop()
	play(&"toss")
