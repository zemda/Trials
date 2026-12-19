class_name WallCoverage
extends RefCounted

## how far from rock the back wall reaches, in cells
var reach := 4


func build(context: DepthContext) -> Image:
	var grid := context.grid
	var bytes := grid.fade_bytes(grid.steps_from(true, reach + 2), reach)
	for y in grid.size.y:
		for x in grid.size.x:
			var i := y * grid.size.x + x
			if bytes[i] != 0 and not context.is_cave(grid.world_origin + (Vector2(x, y) + Vector2.ONE * 0.5) * SolidGrid.TILE):
				bytes[i] = 0
	return grid.to_image(bytes)
