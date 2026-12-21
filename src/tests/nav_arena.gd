class_name NavArena
extends Node2D
## Rows of text from `origin`: '#' solid tile, '/' and '\' 45 degree slopes rising right and left, '.' or ' ' empty, any other character an empty cell that tests look up with cell().

const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"
const SLOPE_UP_RIGHT := [2, Vector2i(0, 0)]
const SLOPE_UP_LEFT := [3, Vector2i(6, 0)]

var tile_map: TileMapLayer
var manager: PathfinderManager
var marks := {}
var solid_cells: Array[Vector2i] = []


static func create(parent: Node, rows: Array, origin := Vector2i.ZERO, offset := Vector2.ZERO,
		background := false, isolated := true) -> NavArena:
	var arena := NavArena.new()
	arena.name = "NavArena"
	if isolated:
		var world := SubViewport.new()
		world.name = "NavArenaWorld"
		world.world_2d = World2D.new()
		world.disable_3d = true
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		parent.add_child(world)
		world.add_child(arena)
		arena.tree_exiting.connect(world.queue_free)
	else:
		parent.add_child(arena)

	arena.tile_map = load(TILE_MAP_SCENE).instantiate()
	arena.tile_map.clear()
	arena.tile_map.position = offset
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var grid_cell := origin + Vector2i(x, y)
			var character := row[x]
			match character:
				"#":
					arena.tile_map.set_cell(grid_cell, 1, Vector2i(1, 1))
					arena.solid_cells.append(grid_cell)
				"/":
					arena.tile_map.set_cell(grid_cell, SLOPE_UP_RIGHT[0], SLOPE_UP_RIGHT[1])
					arena.solid_cells.append(grid_cell)
				"\\":
					arena.tile_map.set_cell(grid_cell, SLOPE_UP_LEFT[0], SLOPE_UP_LEFT[1])
					arena.solid_cells.append(grid_cell)
				".", " ":
					pass
				_:
					arena.marks[character] = grid_cell
	arena.add_child(arena.tile_map)

	arena.manager = PathfinderManager.new()
	arena.manager.name = "Pathfinder"
	arena.manager.tile_map = arena.tile_map
	arena.manager.build_in_background = background
	arena.add_child(arena.manager)
	return arena


func pathfinder() -> Pathfinder:
	return manager.get_pathfinder()


func cell(mark: String) -> Vector2i:
	assert(marks.has(mark), "no cell marked " + mark)
	return marks[mark]


func center(at: Vector2i) -> Vector2:
	return tile_map.to_global(tile_map.map_to_local(at))


func spawn(scene_path: String, at: Vector2i, radius := 0.0) -> Enemy:
	var enemy: Enemy = load(scene_path).instantiate()
	enemy.debug_draw = false
	if radius > 0.0:
		set_body_radius(enemy, radius)
	add_child(enemy)
	enemy.remove_from_group("storable")
	enemy.remove_from_group("Enemies")
	enemy.global_position = pathfinder().standing_position(enemy.get_movement_profile(), at)
	manager.register_character(enemy)
	return enemy


static func set_body_radius(enemy: Enemy, radius: float) -> void:
	var collision: CollisionShape2D = enemy.get_node("CollisionShape2D")
	var shape := collision.shape.duplicate() as CircleShape2D
	shape.radius = radius / collision.scale.x
	collision.shape = shape


func is_solid(at: Vector2i) -> bool:
	return solid_cells.has(at)
