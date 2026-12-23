extends Node

@export var walk: PlayerMovementData

var _usual: PlayerMovementData


func _ready() -> void:
	var player := GameManager.get_player()
	_usual = player.movement_data
	player.movement_data = walk


func _exit_tree() -> void:
	if GameManager.has_player():
		GameManager.get_player().movement_data = _usual
