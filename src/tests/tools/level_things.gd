class_name LevelThings
extends RefCounted
## What of a scene file holds a position in the world: things that stand somewhere, and values of the frames around them.

const HEIGHTS: Array[String] = ["start_height", "stop_height", "zone_below", "backdrop_height"]
## children of a teleport that mark a place of their own
const MARKERS: Array[String] = ["HappyPath", "SadPath"]
const MARGIN := Vector2(800, 600)


class Thing:
	var node: Node2D
	var path := ""
	var world := Transform2D.IDENTITY
	var around := Transform2D.IDENTITY
	var anchor := Vector2.ZERO
	## the thing this one hangs on
	var holder: Thing

	func way(recipe: LevelRecipe) -> Vector2:
		return recipe.point(anchor) - anchor

	func moved(recipe: LevelRecipe) -> Vector2:
		var own := way(recipe) - (holder.way(recipe) if holder != null else Vector2.ZERO)
		return node.position if own == Vector2.ZERO else node.position + around.affine_inverse().basis_xform(own)

	func cell() -> Vector2i:
		return LevelCells.to_cell(anchor)


var things: Array[Thing] = []
## path to node, all that is no thing, hangs on none and is no tile layer
var frames := {}
var layers := {}
var missing: PackedStringArray = []


static func read(scene: SceneText, root: Node) -> LevelThings:
	var found := LevelThings.new()
	var known := {}
	for section in scene.of_kind("node"):
		var path := section.path()
		var node := root.get_node_or_null(path)
		if node == null:
			found.missing.append(path)
			continue
		found._sort_in(node, path, root, known)
	return found


## world transform of a node inside a scene that is in no tree
static func world_of(node: Node) -> Transform2D:
	var world := Transform2D.IDENTITY
	while node is Node2D:
		world = (node as Node2D).transform * world
		node = node.get_parent()
	return world


## rectangles and heights in world coordinates among the properties the file writes for a node
static func values(node: Node, written: PackedStringArray, is_frame: bool) -> PackedStringArray:
	var found: PackedStringArray = []
	for property in written:
		var value: Variant = node.get(property)
		if property in HEIGHTS or (is_frame and (value is Rect2 or value is Array[Rect2])):
			found.append(property)
	return found


static func moved_value(node: Node, property: String, recipe: LevelRecipe) -> Variant:
	if node is Node2D and property in HEIGHTS:
		return recipe.point(Vector2(world_of(node).origin.x, node.get(property))).y
	return recipe.world_value(node.get(property))


static func order_of(node: Node) -> Array:
	return node.get_property_list().map(func(property: Dictionary) -> String: return property["name"])


## the world rectangle a thing with a way, a size or a picture takes, empty for all others
static func footprint(thing: Thing) -> Rect2:
	var node := thing.node
	var box := Rect2()
	var points: Variant = node.get("points")
	var curve: Variant = node.get("curve")
	if points is PackedVector2Array:
		for point: Vector2 in points:
			box = box.expand(point)
	elif curve is Curve2D:
		for i in (curve as Curve2D).point_count:
			box = box.expand((curve as Curve2D).get_point_position(i))
	elif node is Sprite2D:
		box = (node as Sprite2D).get_rect()
	elif LevelCells.symbol_for(node, null) == "^":
		box = Rect2(-16, 0, 64, 16)
	elif node.get("size") is Vector2i:
		var size := Vector2(node.get("size")) * LevelCells.TILE
		box = Rect2(-size / 2.0, size)
	return thing.world * box


func _sort_in(node: Node, path: String, root: Node, known: Dictionary) -> void:
	var holder: Thing = null
	var above := node.get_parent() if node != root else null
	while above != null and holder == null:
		if above is CanvasLayer:
			return
		holder = known.get(above)
		above = above.get_parent() if above != root else null
	if node is TileMapLayer:
		layers[path] = node
		return
	if holder != null and not String(node.name) in MARKERS:
		return
	if not node is Node2D or node == root or (holder == null and (node as Node2D).position == Vector2.ZERO):
		frames[path] = node
		return
	var thing := Thing.new()
	thing.node = node
	thing.path = path
	thing.holder = holder
	thing.world = world_of(node)
	thing.around = world_of(node.get_parent())
	thing.anchor = _anchor(thing, root)
	known[node] = thing
	things.append(thing)


func _anchor(thing: Thing, root: Node) -> Vector2:
	var symbol := LevelCells.symbol_for(thing.node, root)
	if symbol == "^":
		return thing.world * Vector2(15, 8)
	if symbol != "" and thing.holder == null:
		return (Vector2(LevelCells.anchor_cell(thing.node, symbol, thing.world)) + Vector2(0.5, 0.5)) * LevelCells.TILE
	for child in thing.node.get_children():
		if child is CollisionShape2D:
			return thing.world * (child as CollisionShape2D).position
	return thing.world.origin
