extends LevelManager
## a bare room for trying the stone pieces, its ground is given in tiles

@export var ground: Array[Rect2i] = []


func _enter_tree() -> void:
	super()
	var cells: Array[Vector2i] = []
	for rect in ground:
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				cells.append(Vector2i(x, y))
	($Map/base as TileMapLayer).set_cells_terrain_connect(cells, 0, 0)
