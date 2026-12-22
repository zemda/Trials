class_name WeatherSound
extends ClockSound

## dB
@export_range(0.0, 24.0) var behind_walls := 9.0

var _open: float


func _ready() -> void:
	super()
	_open = loudness


func _on_passed(ticks: int) -> void:
	var sound := LevelSound.of(self)
	if sound != null:
		loudness = _open - behind_walls * (1.0 - sound.openness)
	super(ticks)
