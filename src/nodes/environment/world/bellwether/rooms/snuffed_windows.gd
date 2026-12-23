class_name SnuffedWindows
extends SoundCue
## one breath for each window that goes out while its house sags

@export var house: WalkingHouse
@export var loud := 1.0

var _burn := 0


func _physics_process(_delta: float) -> void:
	var burn := ceili(house.lit * (house.build.between_windows.size() + 1))
	if burn == _burn - 1:
		say(&"window_out", loud)
	_burn = burn
