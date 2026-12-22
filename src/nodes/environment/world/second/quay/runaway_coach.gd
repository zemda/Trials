class_name RunawayCoach
extends WreckPiece
## comes from outside the room whose time it runs on

@export var room: RoomClock


## what goes with it asks for its room as soon as it is ready
func _enter_tree() -> void:
	for part in get_children():
		if &"room" in part:
			part.set(&"room", room)


func _find_clock() -> RoomClock:
	return room
