class_name VistaTile
extends Node2D
## Its children come again with every tile of the sheet: each one moves on to the tile the view is at.

## zero takes the size of the art of the sheet
@export var tile := Vector2.ZERO

var _homes := PackedVector2Array()
var _items: Array[Node2D] = []


func _ready() -> void:
	if tile == Vector2.ZERO:
		tile = (get_viewport() as VistaPlane).structure.get_size()
	for child in get_children():
		if child is Node2D:
			_items.append(child)
			_homes.append(child.position)


func _process(_delta: float) -> void:
	var middle := (get_viewport() as VistaPlane).middle()
	for i in _items.size():
		_items[i].position = _homes[i] + ((middle - _homes[i]) / tile).round() * tile
