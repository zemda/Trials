class_name TideMask
extends RefCounted

static var _last: WeakRef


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
	var cell_size := 16.0
	var origin := Vector2.ZERO
	var drawn_from: Array = []
	if not layers.is_empty():
		cell_size = layers[0].tile_set.tile_size.x
		origin = layers[0].global_position + Vector2(rect.position) * cell_size
	for layer in layers:
		drawn_from.append_array([layer.tile_set, layer.global_position, layer.tile_map_data])
	var key := drawn_from.hash()
	var mask: ImageTexture = _last.get_ref() if _last else null
	if mask == null or mask.get_meta(&"key") != key:
		mask = _draw(layers, rect)
		mask.set_meta(&"key", key)
		_last = weakref(mask)
	material.set_shader_parameter("solid_mask", mask)
	material.set_shader_parameter("mask_origin", origin)
	material.set_shader_parameter("cell_size", cell_size)


static func _draw(layers: Array[TileMapLayer], rect: Rect2i) -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(maxi(rect.size.x * rect.size.y, 1))
	for layer in layers:
		var solid := _solid_tiles(layer.tile_set)
		# x y source atlas_x atlas_y alternative per cell, u16 each
		var cells := layer.tile_map_data.slice(2).to_int32_array()
		for i in range(0, cells.size(), 3):
			if solid.has(Vector2i(cells[i + 1], cells[i + 2] & 0xFFFF)):
				bytes[((cells[i] >> 16) - rect.position.y) * rect.size.x + ((cells[i] - rect.position.x) & 0xFFFF)] = 255
	var image := Image.create_from_data(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_R8, bytes)
	return ImageTexture.create_from_image(image)


static func _solid_tiles(tile_set: TileSet) -> Dictionary[Vector2i, bool]:
	var tiles: Dictionary[Vector2i, bool] = {}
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
				tiles[Vector2i(source_id | coords.x << 16, coords.y)] = true
	return tiles
