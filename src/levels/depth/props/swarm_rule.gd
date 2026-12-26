class_name SwarmRule
extends PropRule


func place(context: DepthContext, into: PropLayer) -> void:
	var grid := context.grid
	var spots := PackedVector2Array()
	for cell in grid.edge(Vector2i.UP):
		if not picked(cell):
			continue
		if not await into.pacer.pace():
			return
		var rect := grid.cell_rect(cell)
		var spot := Vector2(rect.get_center().x, rect.position.y)
		if context.is_seen(spot, Vector2i.UP) and allowed(context, spot + Vector2.UP):
			spots.append(spot)
	if spots.is_empty():
		return
	var swarm := scene.instantiate() as CaughtSwarm
	swarm.points = spots
	into.add_child(swarm)
