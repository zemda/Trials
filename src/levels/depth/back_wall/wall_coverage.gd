class_name WallCoverage
extends RefCounted

## how far from rock the back wall reaches, in cells
var reach := 4


func build(context: DepthContext) -> Image:
	var grid := context.grid
	var bytes := grid.fade_bytes(grid.steps_from(true, reach + 2), reach)
	var left := grid.world_origin.x
	var right := left + grid.size.x * SolidGrid.TILE
	for y in grid.size.y:
		var row_y := grid.world_origin.y + (y + 0.5) * SolidGrid.TILE
		var uniform := context.is_row_uniform(row_y, left, right)
		if uniform and context.is_walled(Vector2(left, row_y)):
			continue
		for x in grid.size.x:
			var i := y * grid.size.x + x
			if bytes[i] != 0 and (uniform or not context.is_walled(Vector2(left + (x + 0.5) * SolidGrid.TILE, row_y))):
				bytes[i] = 0
	return grid.to_image(bytes)
