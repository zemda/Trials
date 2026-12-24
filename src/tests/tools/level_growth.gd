class_name LevelGrowth
extends RefCounted
## Applies a recipe to a finished level. The engine works out the values, the files are changed as text, so what the recipe does not touch stays as it is.

const PIECE_SCENE := "user://piece.tscn"
const CAMERA: Array[String] = ["camera_limit_left", "camera_limit_top", "camera_limit_right", "camera_limit_bottom"]
const SIDES: Array[String] = ["offset_left", "offset_top", "offset_right", "offset_bottom"]

## path to the new text, of the level and of the depth scene beside it
var texts := {}
var notes: PackedStringArray = []
var errors: PackedStringArray = []

var _recipe: LevelRecipe
var _scene: SceneText
var _level: Node
var _grounds := {}
var _base: LevelGround
var _areas: Array[Rect2] = []


static func grow(path: String, recipe: LevelRecipe) -> LevelGrowth:
	var growth := LevelGrowth.new()
	growth._recipe = recipe
	growth._run(path)
	return growth


static func open(path: String) -> Node:
	return (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


## scenes of the level's own folder that it places at the origin
static func own_scenes(level: Node) -> Array[Node]:
	var own: Array[Node] = []
	for child in level.get_children():
		if child.scene_file_path.get_base_dir() == level.scene_file_path.get_base_dir() and child.scene_file_path != "":
			own.append(child)
	return own


static func layer_of_rock(level: Node) -> String:
	var pathfinder := level.get_node_or_null("Pathfinder")
	var layer: Node = pathfinder.get("tile_map") if pathfinder != null else null
	return str(level.get_path_to(layer)) if layer != null else "Map/base"


func _run(path: String) -> void:
	_scene = SceneText.parse(FileAccess.get_file_as_string(path))
	_level = open(path)
	if not _level.find_children("*", "TurningHalls", true, false).is_empty():
		errors.append("the level has turned rooms, their rows and doors do not move with a shift")
		return
	var found := _move(_scene, _level)
	for child in own_scenes(_level):
		var own := SceneText.parse(FileAccess.get_file_as_string(child.scene_file_path))
		var root := open(child.scene_file_path)
		_move(own, root)
		root.free()
		texts[child.scene_file_path] = own.text()
	_read_ground(found)
	_take_pieces()
	_write_ground()
	_take_out()
	_move_exit()
	_set_limits()
	texts[path] = _scene.text()
	_level.free()


func _move(scene: SceneText, root: Node) -> LevelThings:
	var found := LevelThings.read(scene, root)
	for path in found.missing:
		errors.append("node %s of the file is not in the scene" % path)
	for thing in found.things:
		if thing.moved(_recipe) != thing.node.position:
			_put(scene, thing.path, thing.node, "position", thing.moved(_recipe))
		if _recipe.splits(LevelThings.footprint(thing)):
			notes.append("%s reaches over a cut, it goes as a whole with cell %s" % [thing.path, thing.cell()])
		_move_values(scene, thing.path, thing.node, false)
	for path: String in found.frames:
		_move_values(scene, path, found.frames[path], true)
	return found


func _move_values(scene: SceneText, path: String, node: Node, is_frame: bool) -> void:
	for property in LevelThings.values(node, scene.node(path).properties(), is_frame):
		var value: Variant = LevelThings.moved_value(node, property, _recipe)
		if value != node.get(property):
			_put(scene, path, node, property, value)


func _put(scene: SceneText, path: String, node: Node, property: String, value: Variant) -> void:
	scene.node(path).put(property, value, LevelThings.order_of(node))


func _read_ground(found: LevelThings) -> void:
	for path: String in found.layers:
		var ground := LevelGround.read(found.layers[path])
		for shift in _recipe.shifts:
			ground.shift(shift)
		_grounds[path] = ground
	_base = _grounds.get(layer_of_rock(_level))
	if _base == null:
		errors.append("no tile layer %s" % layer_of_rock(_level))
		_base = LevelGround.new()


func _write_ground() -> void:
	for path: String in _grounds:
		var ground: LevelGround = _grounds[path]
		ground.join()
		for problem in ground.errors:
			errors.append("%s: %s" % [path, problem])
		var layer := _level.get_node(path) as TileMapLayer
		if ground.data() != layer.tile_map_data:
			_put(_scene, path, layer, "tile_map_data", ground.data())


func _take_pieces() -> void:
	var taken := {}
	for section in _scene.of_kind("node"):
		taken[section.attribute("name")] = true
	for i in _recipe.pieces.size():
		var path := _recipe.pieces[i]
		var piece := LevelBuilder.build_piece(FileAccess.get_file_as_string(path), _base.tiles, taken)
		var root: Node = piece["root"]
		for problem: String in piece["errors"]:
			errors.append("%s: %s" % [path.get_file(), problem])
		if (piece["errors"] as PackedStringArray).is_empty():
			var area: Rect2i = piece["area"]
			_areas.append(Rect2(area.position * LevelCells.TILE, area.size * LevelCells.TILE))
			_note_covered(path.get_file(), piece)
			for ground: LevelGround in _grounds.values():
				ground.cut(piece["cleared"])
			_base.put(piece["solid"])
			_take_things(root, "piece%d" % (i + 1), taken)
		root.free()


func _note_covered(piece_name: String, piece: Dictionary) -> void:
	var known := {}
	for cell: Vector2i in piece["solid"] + piece["cleared"]:
		known[cell] = true
	var area: Rect2i = piece["area"]
	var covered := _base.tiles.keys().filter(func(cell: Vector2i) -> bool: return area.has_point(cell) and not known.has(cell)).size()
	if covered > 0:
		notes.append("%s: %d tiles that were there stand on under its blanks, '.' cuts them away" % [piece_name, covered])


func _take_things(root: Node, tag: String, taken: Dictionary) -> void:
	for node in root.find_children("*", "Node2D", true, false):
		if node.owner == root and (node.get_parent() == root or not node.get_parent() is Node2D):
			(node as Node2D).position += _base.slack
	if taken.has("PhaseController") and root.has_node("PhaseController"):
		root.get_node("PhaseController").free()
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, PIECE_SCENE)
	var text := SceneText.parse(FileAccess.get_file_as_string(PIECE_SCENE))
	var filled := {}
	for section in text.of_kind("node"):
		filled[section.path().get_slice("/", 0)] = filled.has(section.path().get_slice("/", 0))
	for section in _scene.adopt(text, tag):
		var top := section.path().get_slice("/", 0)
		if top == "." or (LevelBuilder.CONTAINERS.has(top) and not filled[top]):
			continue
		taken[section.attribute("name")] = true
		if section.path() == top:
			if _scene.node(top) == null:
				_add(section, _place_of(top))
		else:
			_add(section, top)
	for section in text.of_kind("editable"):
		_scene.add_editable(section)


func _add(section: SceneText.Section, behind: String) -> void:
	section.head = RegEx.create_from_string(" (unique_id=\\d+|parent_id_path=PackedInt32Array\\([^)]*\\))").sub(section.head, "", true)
	_scene.add_node(section, behind)


## the container a new one goes behind, in the order the builder gives them
func _place_of(top: String) -> String:
	for i in range(LevelBuilder.CONTAINERS.find(top) if top in LevelBuilder.CONTAINERS else LevelBuilder.CONTAINERS.size(), 0, -1):
		if _scene.node(LevelBuilder.CONTAINERS[i - 1]) != null:
			return LevelBuilder.CONTAINERS[i - 1]
	return "Map"


func _take_out() -> void:
	for flag in _recipe.removed:
		var node := _level.find_child(flag, true, false)
		if node == null or LevelCells.symbol_for(node, _level) != "C":
			errors.append("remove: no flag '%s'" % flag)
		else:
			_scene.remove_node(str(_level.get_path_to(node)))


static func exit_position(level_exit: Node2D, recipe: LevelRecipe) -> Vector2:
	return level_exit.position + Vector2(recipe.exit[0] - LevelCells.to_cell(level_exit.position)) * LevelCells.TILE


func _move_exit() -> void:
	if _recipe.exit.is_empty():
		return
	for child in _level.get_children():
		if child.scene_file_path == LevelBuilder.DONE_SCENE:
			_put(_scene, child.name, child, "position", exit_position(child, _recipe))
			return
	errors.append("exit: the level has no LevelDoneArea")


## camera limits and kill height the level ends up with
static func limits_of(level: Node, recipe: LevelRecipe) -> Dictionary:
	var camera := recipe.rect(_rect_of(level, CAMERA))
	var limits := {CAMERA[0]: camera.position.x, CAMERA[1]: camera.position.y, CAMERA[2]: camera.end.x, CAMERA[3]: camera.end.y,
			"respawn_height": recipe.height(level.get("respawn_height"))}
	limits.merge(recipe.limits, true)
	return limits


func _set_limits() -> void:
	var limits := limits_of(_level, _recipe)
	for property: String in limits:
		if limits[property] != _level.get(property):
			_put(_scene, ".", _level, property, limits[property])
	var camera := Rect2(limits[CAMERA[0]], limits[CAMERA[1]], limits[CAMERA[2]] - limits[CAMERA[0]], limits[CAMERA[3]] - limits[CAMERA[1]])
	for i in _areas.size():
		if not camera.encloses(_areas[i]):
			notes.append("piece %d reaches out of the camera limits %s" % [i + 1, camera])
		if _areas[i].end.y > limits["respawn_height"]:
			notes.append("piece %d reaches below respawn_height %s" % [i + 1, limits["respawn_height"]])
	_stretch_background(camera, not _recipe.limits.is_empty())


func _stretch_background(camera: Rect2, wider: bool) -> void:
	var background := _level.get_node_or_null("Background")
	if background == null:
		return
	var old := _rect_of(background, SIDES)
	var cover := _recipe.rect(old)
	for area: Rect2 in _areas + ([camera] as Array[Rect2] if wider else [] as Array[Rect2]):
		cover = cover.merge(area.grow_individual(LevelThings.MARGIN.x, LevelThings.MARGIN.y, LevelThings.MARGIN.x, LevelThings.MARGIN.y))
	var sides := [cover.position.x, cover.position.y, cover.end.x, cover.end.y]
	for i in SIDES.size():
		if sides[i] != background.get(SIDES[i]):
			_put(_scene, "Background", background, SIDES[i], sides[i])


static func _rect_of(node: Node, sides: Array[String]) -> Rect2:
	return Rect2(node.get(sides[0]), node.get(sides[1]), node.get(sides[2]) - node.get(sides[0]), node.get(sides[3]) - node.get(sides[1]))
