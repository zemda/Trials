class_name Rattles
extends SoundCue
## what is loose in a room jumps at every foot of its house, heard by him who is in there

@export var house: WalkingHouse
@export var key: StringName
@export var loud := 1.0
## while he is in there everything outside is muffled
@export var hushes := false

var _hushed := false


func _ready() -> void:
	house.trod.connect(_jump)
	set_physics_process(hushes)


func _physics_process(_delta: float) -> void:
	var sound := LevelSound.of(self)
	if sound != null and _hushed != _has_him():
		_hushed = not _hushed
		sound.indoors = _hushed


func _jump(force: float) -> void:
	if _has_him():
		say(key, force * loud)


func _has_him() -> bool:
	return HouseInside.shelters_him() and WalkingHouse.mount() == house
