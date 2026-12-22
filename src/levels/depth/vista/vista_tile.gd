class_name VistaTile
extends Node2D
## Its children come again with every tile of the sheet: each one moves on to the tile the view is at.

## zero takes the size of the art of the sheet
@export var tile := Vector2.ZERO

var _shift := 0.0
var _homes := PackedVector2Array()
var _items: Array[Node2D] = []


func _ready() -> void:
	var plane := get_viewport() as VistaPlane
	if tile == Vector2.ZERO:
		tile = plane.structure.get_size()
		_shift = plane.storey_shift
	for child in get_children():
		if child is Node2D:
			_items.append(child)
			_homes.append(child.position)


func _process(_delta: float) -> void:
	var middle := (get_viewport() as VistaPlane).middle()
	for i in _items.size():
		var home := _homes[i]
		var storey := roundf((middle.y - home.y) / tile.y)
		home += Vector2(-storey * _shift, storey * tile.y)
		_items[i].position = Vector2(home.x + roundf((middle.x - home.x) / tile.x) * tile.x, home.y)
