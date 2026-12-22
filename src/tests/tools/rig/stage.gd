extends RefCounted
## builds what one take needs into the empty stage level
## {"tiles": [Rect2i], "props": [[scene path, position, {property: value}]]}, "children" places the scene's own children

const LEVEL := "res://tests/fixtures/motion_stage.tscn"
const FLOOR := Rect2i(-8, 20, 100, 8)


static func build(level: Node, stage: Dictionary, start: Vector2) -> void:
	var rects: Array = stage.get("tiles", []).duplicate()
	rects.append(FLOOR)
	var cells: Array[Vector2i] = []
	for rect: Rect2i in rects:
		for x in rect.size.x:
			for y in rect.size.y:
				cells.append(rect.position + Vector2i(x, y))
	var tiles := level.get_node("Map/base") as TileMapLayer
	tiles.set_cells_terrain_connect(cells, 0, 0)
	(level.get_node("PlayerStartPoint") as Node2D).position = start
	for prop: Array in stage.get("props", []):
		_place(level, prop)


static func _place(level: Node, prop: Array) -> void:
	var node := (load(prop[0]) as PackedScene).instantiate() as Node2D
	node.position = prop[1]
	var properties: Dictionary = prop[2] if prop.size() > 2 else {}
	for key: String in properties:
		if key == "children":
			for child: String in properties[key]:
				(node.get_node(child) as Node2D).position = properties[key][child]
		else:
			node.set(key, properties[key])
	level.add_child(node)
