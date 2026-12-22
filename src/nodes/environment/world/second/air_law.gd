class_name AirLaw
extends WorldLaw
## time passes only while the player's feet are off the ground

var _player: Player:
	get:
		return GameManager.get_player()
## the drop from a flag to the ground is free, not the one into the next act
var _has_stood := false
var _was_gone := false

@onready var _second_back: SecondBack = $SecondBack


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_has_stood = _player.is_carried


func reset() -> void:
	_has_stood = false


func pace() -> int:
	if _player.is_dead or not _player.is_physics_processing():
		_was_gone = true
		return 0
	if _was_gone:
		# is_on_floor still tells where he died
		_was_gone = false
		return 0
	var back := _second_back.pull()
	if back > 0:
		return -back
	if _player.is_on_floor():
		_has_stood = true
		return 0
	return 1 if _has_stood else 0
