class_name SoundFuse
extends AudioStreamPlayer2D
## a warning as long as what it warns of, cut off in the tick that stops

@export var key: StringName
## px it can be heard over
@export var reach := 1100.0

var _part := 0.0
var _is_fed := false


func _init() -> void:
	bus = LevelSound.BUS
	attenuation = LevelSound.FALLOFF
	panning_strength = LevelSound.SIDES


func _ready() -> void:
	max_distance = reach


## whoever is stopped because he is dead does not feed it any more
func _physics_process(_delta: float) -> void:
	if playing and not _is_fed:
		stop()
	_is_fed = false


## in every tick, part is how much of it is over, takes the s for all of it
func burn(part: float, takes: float) -> void:
	_is_fed = true
	var burns := part > _part and part < 1.0
	_part = part
	if burns == playing:
		return
	if burns:
		_light(takes)
	else:
		stop()


func _light(takes: float) -> void:
	var sound := LevelSound.of(self)
	var found: Array = sound.kit.takes(key) if sound != null and sound.listens() else []
	if found.is_empty():
		return
	stream = found[0]
	pitch_scale = stream.get_length() / takes
	play(_part * stream.get_length())
