class_name RainOverRoofs
extends RainOutside
## Rain over a town whose houses fly, it stays out of them as well


func _find_roofs() -> void:
	super()
	var paint := (get_child(0) as CaughtSwarm).material as ShaderMaterial
	var first := int(paint.get_shader_parameter(&"first_column"))
	var roofs := paint.get_shader_parameter(&"roofs") as ImageTexture
	var heights := roofs.get_image()
	for house: Node in LevelManager.of(self).find_children("*", "ThrownHouse", true, false):
		for walls: TileMapLayer in house.find_children("*", "TileMapLayer", true, false):
			var used := walls.get_used_rect()
			var box := walls.get_global_transform() * Rect2(used.position * TILE, used.size * TILE)
			for column in range(floori(box.position.x / TILE) - first, ceili(box.end.x / TILE) - first):
				heights.set_pixel(column, 0, Color(minf(heights.get_pixel(column, 0).r, box.position.y), 0.0, 0.0))
	roofs.update(heights)
