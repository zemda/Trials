class_name RoomNumber
extends Node2D
## painted on the wall where a room starts, stands on its floor

const GROUP := &"room_numbers"

@export var number := 1


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	($Label as Label).text = str(number)
