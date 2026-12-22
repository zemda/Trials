class_name SoundCue
extends Node2D
## says what happened here, the map's sound kit decides what is heard

## px it can be heard over
@export var reach := 640.0
## how much the space round it answers
@export_range(0.0, 1.0, 0.05) var echo := 0.0
## it is made of the same as the blocks of the map
@export var on_ground := false


func say(key: StringName, force := 1.0) -> void:
	say_at(global_position, key, force)


func say_at(at: Vector2, key: StringName, force := 1.0) -> void:
	var sound := LevelSound.of(self)
	if sound != null and sound.listens():
		var place := LevelSound.seen_at(self, at)
		sound.play(key, place, force, reach, on_ground)
		sound.echo(place, force * echo, reach)


func say_by(force: float, key: StringName) -> void:
	say(key, force)


func say_either(on: bool, key_on: StringName, key_off: StringName) -> void:
	say(key_on if on else key_off)
