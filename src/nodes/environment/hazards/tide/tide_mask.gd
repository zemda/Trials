class_name TideMask
extends RefCounted


static func bake(level: Node, material: ShaderMaterial) -> void:
	var layers: Array[TileMapLayer] = []
	if level:
		for node in level.find_children("*", "TileMapLayer", true, false):
			var layer := node as TileMapLayer
			if layer.tile_set and layer.tile_set.get_physics_layers_count() > 0 and (layers.is_empty() or layer.global_position == layers[0].global_position):
				layers.append(layer)
	var rect := Rect2i()
	for layer in layers:
		rect = layer.get_used_rect() if rect.size == Vector2i.ZERO else rect.merge(layer.get_used_rect())
	var bytes := PackedByteArray()
	bytes.resize(maxi(rect.size.x * rect.size.y, 1))
	for layer in layers:
		for cell in _solid_cells(layer):
			var at := cell - rect.position
			bytes[at.y * rect.size.x + at.x] = 255
	var image := Image.create_from_data(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_R8, bytes)
	var cell_size := 16.0
	var origin := Vector2.ZERO
	if not layers.is_empty():
		cell_size = layers[0].tile_set.tile_size.x
		origin = layers[0].global_position + Vector2(rect.position) * cell_size
	material.set_shader_parameter("solid_mask", ImageTexture.create_from_image(image))
	material.set_shader_parameter("mask_origin", origin)
	material.set_shader_parameter("cell_size", cell_size)


static func _solid_cells(layer: TileMapLayer) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var tile_set := layer.tile_set
	var full := Vector2(tile_set.tile_size)
	for index in tile_set.get_source_count():
		var source_id := tile_set.get_source_id(index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		for tile in source.get_tiles_count():
			var coords := source.get_tile_id(tile)
			var data := source.get_tile_data(coords, 0)
			if data.get_collision_polygons_count(0) == 0:
				continue
			var points := data.get_collision_polygon_points(0, 0)
			var box := Rect2(points[0], Vector2.ZERO)
			for point in points:
				box = box.expand(point)
			if points.size() == 4 and box.size.is_equal_approx(full):
				cells.append_array(layer.get_used_cells_by_id(source_id, coords))
	return cells
