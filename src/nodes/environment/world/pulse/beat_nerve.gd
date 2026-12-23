class_name BeatNerve
extends NerveVein
## lights up with every beat of the heart it hears

const EVENED := 3

## px/s the light of a beat runs along it
@export var pace := 1400.0


func _listen() -> void:
	Heartbeat.of(self).beat.connect(_run)


func _run() -> void:
	shine(_length() / pace)


func _grown() -> PackedVector2Array:
	var line := super()
	for round in EVENED:
		for i in range(1, line.size() - 1):
			line[i] = (line[i - 1] + line[i] * 2.0 + line[i + 1]) * 0.25
	return line
