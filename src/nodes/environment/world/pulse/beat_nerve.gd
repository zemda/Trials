class_name BeatNerve
extends NerveVein
## lights up with every beat of the heart it hears


func _listen() -> void:
	Heartbeat.of(self).beat.connect(shine)
