class_name LevelComparison
extends RefCounted
## Holds a grown level against the untouched one: every old tile and object has to be where the recipe sends it and else the same.

## what is not as it was, and what only wants a look
var differences: PackedStringArray = []
var notes: PackedStringArray = []

var _recipe: LevelRecipe
var _old: Node
var _new: Node
var _pieces: Array[Dictionary] = []


static func compare(old_folder: String, path: String, recipe: LevelRecipe) -> LevelComparison:
	var comparison := LevelComparison.new()
	comparison._recipe = recipe
	comparison._old = LevelGrowth.open(old_folder.path_join(path.get_file()))
	comparison._new = LevelGrowth.open(path)
	comparison._compare_level(old_folder.path_join(path.get_file()), path)
	for own in LevelGrowth.own_scenes(comparison._new):
		var before := old_folder.path_join(own.scene_file_path.get_file())
		var roots := [LevelGrowth.open(before), LevelGrowth.open(own.scene_file_path)]
		comparison._compare_nodes(_text(before), roots[0], _text(own.scene_file_path), roots[1], {})
		roots.map(func(root: Node) -> void: root.free())
	comparison._old.free()
	comparison._new.free()
	for piece in comparison._pieces:
		piece["root"].free()
	return comparison


static func _text(path: String) -> SceneText:
	return SceneText.parse(FileAccess.get_file_as_string(path))


func _compare_level(before: String, after: String) -> void:
	var old_text := _text(before)
	var found := LevelThings.read(old_text, _old)
	var tiles := {}
	for path: String in found.layers:
		tiles[path] = _expected_ground(found.layers[path])
	var rock: String = LevelGrowth.layer_of_rock(_old)
	for path in _recipe.pieces:
		var piece := LevelBuilder.build_piece(FileAccess.get_file_as_string(path), tiles[rock], {})
		_pieces.append(piece)
		for layer: String in tiles:
			for cell: Vector2i in piece["cleared"]:
				tiles[layer].erase(cell)
		for cell: Vector2i in piece["solid"]:
			if not tiles[rock].has(cell):
				tiles[rock][cell] = null
	for path: String in tiles:
		if _new.get_node_or_null(path) is TileMapLayer:
			_compare_ground(path, tiles[path], LevelGround.read(found.layers[path]).tiles, LevelGround.read(_new.get_node(path)).tiles)
	_look_around(found, rock)

	var wanted := LevelGrowth.limits_of(_old, _recipe)
	_compare_nodes(old_text, _old, _text(after), _new, wanted)


## cell to the cell the tile stood on before, null for new rock
func _expected_ground(layer: TileMapLayer) -> Dictionary:
	var ground := {}
	for cell: Vector2i in LevelGround.read(layer).tiles:
		ground[cell] = cell
	for shift in _recipe.shifts:
		var moved := {}
		for cell: Vector2i in ground:
			moved[shift.cell(cell)] = ground[cell]
		for cell in shift.filled(moved):
			if not moved.has(cell):
				moved[cell] = null
		ground = moved
	return ground


func _compare_ground(path: String, wanted: Dictionary, old: Dictionary, new: Dictionary) -> void:
	var repainted := 0
	for cell: Vector2i in wanted:
		var from: Variant = wanted[cell]
		if not new.has(cell):
			differences.append("%s: no tile at %s%s" % [path, cell, "" if from == null else ", it came from %s" % from])
		elif from != null and new[cell] != old[from]:
			repainted += 1
			if LevelGround.AROUND.all(func(side: Vector2i) -> bool: return wanted.has(cell + side) == old.has(from + side)):
				differences.append("%s: the tile at %s looks different and nothing around it changed" % [path, cell])
	for cell: Vector2i in new:
		if not wanted.has(cell):
			differences.append("%s: a tile at %s that no piece names" % [path, cell])
	if repainted > 0:
		notes.append("%s: %d of %d old tiles have a new edge" % [path, repainted, old.size()])


func _look_around(found: LevelThings, rock: String) -> void:
	var old := LevelGround.read(_old.get_node(rock)).tiles
	var new := LevelGround.read(_new.get_node(rock)).tiles if _new.has_node(rock) else {}
	for thing in found.things:
		var there := LevelCells.to_cell(_recipe.point(thing.anchor))
		for i in 25:
			var side := Vector2i(i % 5 - 2, i / 5 - 2)
			if old.has(thing.cell() + side) != new.has(there + side):
				notes.append("%s at %s, before %s: the rock beside it changed" % [thing.path, there, thing.cell()])
				break


func _compare_nodes(old_text: SceneText, old: Node, new_text: SceneText, new: Node, limits: Dictionary) -> void:
	var found := LevelThings.read(old_text, old)
	var expected := {}
	for thing in found.things:
		expected[thing.path] = thing.moved(_recipe)
	var kept: PackedStringArray = []
	for section in old_text.of_kind("node"):
		var path := section.path()
		var node := old.get_node(path)
		if limits != {} and _is_removed(node, old):
			if new.has_node(path):
				differences.append("%s is still there" % path)
			continue
		kept.append(path)
		if not new.has_node(path):
			differences.append("%s is gone" % path)
			continue
		var wanted := limits.duplicate() if path == "." else {}
		if expected.has(path):
			wanted["position"] = expected[path]
		if limits != {} and node.scene_file_path == LevelBuilder.DONE_SCENE and not _recipe.exit.is_empty():
			wanted["position"] = LevelGrowth.exit_position(node, _recipe)
		for property in LevelThings.values(node, section.properties(), found.frames.has(path)):
			wanted[property] = LevelThings.moved_value(node, property, _recipe)
		_compare_node(path, node, new.get_node(path), wanted)
	_compare_order(kept, new_text)
	_compare_new(kept, new_text, new)
	for kind: String in ["connection", "editable"]:
		var heads := new_text.of_kind(kind).map(func(section: SceneText.Section) -> String: return section.head)
		for section in old_text.of_kind(kind):
			if not heads.has(section.head):
				differences.append("%s is gone" % section.head)


func _is_removed(node: Node, root: Node) -> bool:
	return node != root and (_recipe.removed.has(node.name) or _is_removed(node.get_parent(), root))


func _compare_node(path: String, old: Node, new: Node, wanted: Dictionary) -> void:
	if old.get_class() != new.get_class() or old.scene_file_path != new.scene_file_path and path != ".":
		differences.append("%s is another kind of object" % path)
		return
	if old.get_groups() != new.get_groups():
		differences.append("%s is in other groups" % path)
	for entry in old.get_property_list():
		var property: String = entry["name"]
		if not entry["usage"] & PROPERTY_USAGE_STORAGE or (old is TileMapLayer and property == "tile_map_data"):
			continue
		var target: Variant = wanted.get(property, old.get(property))
		if path == "Background" and property in LevelGrowth.SIDES:
			var outward := -1.0 if property in ["offset_left", "offset_top"] else 1.0
			if (new.get(property) - target) * outward >= 0.0:
				continue
		if not _is_same(target, new.get(property), old, new):
			differences.append("%s: %s is %s, not %s" % [path, property, new.get(property), target])


func _is_same(old: Variant, new: Variant, old_node: Node, new_node: Node) -> bool:
	if old is Dictionary and new is Dictionary:
		return _is_same(old.keys(), new.keys(), old_node, new_node) and _is_same(old.values(), new.values(), old_node, new_node)
	if old is Array and new is Array:
		return old.size() == new.size() and range(old.size()).all(func(i: int) -> bool: return _is_same(old[i], new[i], old_node, new_node))
	if not old is Object or not new is Object:
		return typeof(old) == typeof(new) and old == new
	if old is Node and new is Node:
		return old_node.get_path_to(old) == new_node.get_path_to(new)
	if old is Resource and new is Resource and (old.resource_path == "" or old.resource_path.contains("::")):
		return old.get_class() == new.get_class() and old.get_property_list().all(func(entry: Dictionary) -> bool:
			return not entry["usage"] & PROPERTY_USAGE_STORAGE or entry["name"] in ["resource_path", "resource_scene_unique_id"] \
					or _is_same(old.get(entry["name"]), new.get(entry["name"]), old_node, new_node))
	return old == new


func _compare_order(kept: PackedStringArray, new_text: SceneText) -> void:
	var order := new_text.of_kind("node").map(func(section: SceneText.Section) -> String: return section.path()).filter(
			func(path: String) -> bool: return kept.has(path))
	if order != Array(kept).filter(func(path: String) -> bool: return order.has(path)):
		differences.append("the old objects are in another order")


## what is new has to be what the pieces place, no more and no less
func _compare_new(kept: PackedStringArray, new_text: SceneText, new: Node) -> void:
	var is_level := new == _new
	var slack := LevelGround.read(_old.get_node(LevelGrowth.layer_of_rock(_old))).slack
	var placed := {}
	for piece in _pieces if is_level else ([] as Array[Dictionary]):
		for node: Node in _placed_in(piece["root"]):
			var key := [node.get_class(), node.scene_file_path, LevelThings.world_of(node).origin.round() + slack]
			placed[key] = placed.get(key, 0) + 1
	for section in new_text.of_kind("node"):
		var node := new.get_node_or_null(section.path())
		if kept.has(section.path()) or not node is Node2D or not new.get_path_to(node.get_parent()) in _plain(new):
			continue
		var key := [node.get_class(), node.scene_file_path, LevelThings.world_of(node).origin.round()]
		if placed.get(key, 0) == 0:
			differences.append("%s at %s is in no piece" % [section.path(), LevelCells.to_cell(key[2])])
		else:
			placed[key] -= 1
	for key: Array in placed:
		if placed[key] > 0:
			differences.append("%d of %s at %s of a piece missing" % [placed[key], (key[1] as String).get_file(), LevelCells.to_cell(key[2])])


func _placed_in(root: Node) -> Array[Node]:
	return root.find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool:
		return node.owner == root and (node.get_parent() == root or not node.get_parent() is Node2D))


func _plain(root: Node) -> Array:
	return [NodePath(".")] + root.get_children().filter(func(node: Node) -> bool: return not node is Node2D).map(
			func(node: Node) -> NodePath: return root.get_path_to(node))
