class_name StillSound
extends AudioStreamPlayer

const ENTRY := 5.6


func _ready() -> void:
	WorldLaw.of(self).felt.connect(_on_felt)
	play(ENTRY)


func _on_felt(flow: int) -> void:
	if flow == 0:
		play()
	else:
		stop()
