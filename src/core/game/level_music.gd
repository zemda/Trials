class_name LevelMusic
extends AudioStreamPlayer

const USUAL := preload("res://assets/effects_sounds/suno_level_looped.ogg")


func _init() -> void:
	bus = &"Music"


func play_for(scene: String) -> void:
	var level := LevelCatalog.find(scene)
	var track := level.music if level != null and level.music != null else USUAL
	if stream != track or not playing:
		stream = track
		play()
