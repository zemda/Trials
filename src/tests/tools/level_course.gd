class_name LevelCourse
extends RefCounted

const LENGTH := 12


static func of(level: LevelInfo) -> String:
	var acts := PackedStringArray()
	for scene in level.timed_scenes():
		acts.append("\n".join(marks_of(scene)))
	return "\nact\n".join(acts).sha256_text().left(LENGTH)


# sorted, node order and names do not count
static func marks_of(scene: String) -> PackedStringArray:
	var level: LevelManager = (load(scene) as PackedScene).instantiate()
	var found := {"start %s" % _place(level.player_start_point.position): true}
	_collect(level, Transform2D.IDENTITY, found)
	level.free()
	var marks := PackedStringArray(found.keys())
	marks.sort()
	return marks


static func _collect(node: Node, parent: Transform2D, found: Dictionary) -> void:
	var xform := parent
	if node is Node2D:
		xform = parent * (node as Node2D).transform
	if node is TileMapLayer:
		_add_cells(node as TileMapLayer, xform, found)
	elif node is StaticBody2D:
		found["body %s %s" % [_place(xform.origin), _extent(node as StaticBody2D, xform)]] = true
	elif node is Checkpoint:
		found["flag %s" % _place(xform.origin)] = true
	elif node is LevelDoneArea:
		found["exit %s" % _place(xform.origin)] = true
	elif node.scene_file_path == LevelLayout.TELEPORT_SCENE:
		var ends := ["HappyPath", "SadPath"].map(func(end: String) -> Vector2i: return _place(xform * (node.get_node(end) as Node2D).position))
		found["portal %s %s" % [_place(xform.origin), ends]] = true
	for child in node.get_children():
		_collect(child, xform, found)


static func _add_cells(layer: TileMapLayer, xform: Transform2D, found: Dictionary) -> void:
	if not layer.enabled or not layer.collision_enabled or layer.tile_set == null:
		return
	for cell in layer.get_used_cells():
		var data := layer.get_cell_tile_data(cell)
		if data != null and data.get_collision_polygons_count(0) > 0:
			found["tile %s" % _place(xform * layer.map_to_local(cell))] = true


# many bodies build their shape only when they run, a property sizes it
static func _extent(body: StaticBody2D, xform: Transform2D) -> Array:
	var extent := [body.get("size"), body.get("cells")]
	for child in body.get_children():
		var shape := child as CollisionShape2D
		if shape != null and shape.shape != null and not shape.disabled:
			var box := (xform * shape.transform) * shape.shape.get_rect()
			extent.append([_place(box.position), _place(box.end)])
		var polygon := child as CollisionPolygon2D
		if polygon != null and not polygon.disabled:
			extent.append(Array((xform * polygon.transform) * polygon.polygon).map(_place))
	return extent


# half pixels, a float a hair off must not change the hash
static func _place(point: Vector2) -> Vector2i:
	return Vector2i((point * 2.0).round())
