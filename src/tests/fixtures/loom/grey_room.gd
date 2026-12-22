extends LevelManager
## a grey room whose rock is a list of tile boxes

@export var solids: Array[Rect2i] = []


func _enter_tree() -> void:
	var cells: Array[Vector2i] = []
	for box in solids:
		for x in range(box.position.x, box.end.x):
			for y in range(box.position.y, box.end.y):
				cells.append(Vector2i(x, y))
	($Map/base as TileMapLayer).set_cells_terrain_connect(cells, 0, 0)
