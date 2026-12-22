class_name SwarmRule
extends PropRule
## one swarm for all the ground it finds, its things start on the surface


func place(context: DepthContext, into: PropLayer) -> void:
	var grid := context.grid
	var area := grid.cells()
	var spots := PackedVector2Array()
	for y in range(area.position.y, area.end.y):
		if not await into.pacer.pace():
			return
		for x in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			if not grid.is_solid(cell) or grid.is_solid(cell + Vector2i.UP) or not picked(cell):
				continue
			var spot := Vector2(grid.cell_rect(cell).get_center().x, grid.cell_rect(cell).position.y)
			if context.is_seen(spot, Vector2i.UP) and allowed(context, spot + Vector2.UP):
				spots.append(spot)
	if spots.is_empty():
		return
	var swarm := scene.instantiate() as CaughtSwarm
	swarm.points = spots
	into.add_child(swarm)
