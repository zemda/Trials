class_name LeadsUnder
extends Node
## a house without him goes ahead under what hangs too low, on its knees, and steps aside

@export var house: WalkingHouse
## its middle is over this x once nothing hangs over it any more
@export var past := 0.0
## it goes in under there, the icon of what gets his own down flares
@export var under := 0.0
@export var shows: StringName = &"slam"

var _goes := false
var _shown := false


func _init() -> void:
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	set_physics_process(false)


func reset() -> void:
	_goes = false
	_shown = false
	set_physics_process(false)


func go() -> void:
	if _goes or house.at.x >= past:
		return
	_goes = true
	house.bolt(past)
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if not _shown and house.at.x >= under:
		_shown = true
		GameManager.get_player().abilities.point_at(shows)
	if house.at.x < past - 4.0:
		house.duck()
	elif WalkingHouse.mount() != house and house.cross():
		reset()
