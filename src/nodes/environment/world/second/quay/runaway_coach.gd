class_name RunawayCoach
extends WreckPiece

@export var room: RoomClock


func _enter_tree() -> void:
	for part in get_children():
		if &"room" in part:
			part.set(&"room", room)


func _find_clock() -> RoomClock:
	return room
