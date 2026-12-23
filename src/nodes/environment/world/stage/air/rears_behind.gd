class_name RearsBehind
extends Node
## What comes after him lies low until he is past this place, then it stands up behind him. Him it has it rolls over.

@export var clock: RoomClock
@export var past: Node2D

var _is_up := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	_is_up = _is_up or player.global_position.x > past.global_position.x
	if not _is_up:
		clock.ticks = 0
	elif clock.ticks == 0:
		clock.ticks = 1
	elif player.is_dead:
		clock.ticks += 1


func reset() -> void:
	_is_up = false
