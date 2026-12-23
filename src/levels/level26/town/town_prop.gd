class_name TownProp
extends WaterProp


func _ready() -> void:
	var room: Node2D = get_parent()
	for spot: Node2D in get_children():
		spot.position.x += room.global_position.x
	super()
