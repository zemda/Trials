class_name TownProp
extends WaterProp
## A row of the same thing over the water of the village, placed inside a room.


func _ready() -> void:
	var room: Node2D = get_parent()
	for spot: Node2D in get_children():
		spot.position.x += room.global_position.x
	super()
