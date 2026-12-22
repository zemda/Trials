class_name StillSound
extends AudioStreamPlayer
## what he hears while the world stands, it begins anew each time the lid comes down

## when the level starts it has been standing for a while
const ENTRY := 5.6


func _ready() -> void:
	WorldLaw.of(self).felt.connect(_on_felt)
	play(ENTRY)


func _on_felt(flow: int) -> void:
	if flow == 0:
		play()
	else:
		stop()
