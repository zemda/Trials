class_name NavArena
extends Node2D
## A small level built in code from text rows, for pathfinding tests.
##
## Each row is one row of cells, top to bottom, starting at `origin` (the cell
## of the first character of the first row). '#' is a solid tile, '/' and '\'
## are 45 degree slopes rising to the right and to the left, '.' or ' ' is
## empty, any other character marks an empty cell that tests look up with cell().

const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"
const SLOPE_UP_RIGHT := [2, Vector2i(0, 0)] # source id, atlas coords in level_tile_map.tscn
const SLOPE_UP_LEFT := [3, Vector2i(6, 0)]

var tile_map: TileMapLayer
var manager: PathfinderManager
var marks := {}
var solid_cells: Array[Vector2i] = []


## Builds the arena under parent. offset moves the tile map like a level may.
## An isolated arena gets a physics world of its own, so a level that an earlier
## test left loaded cannot collide with its bodies; the chase tests need the
## level's player and build a shared one far away from the level instead.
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
			var cell := origin + Vector2i(x, y)
			var character := row[x]
			match character:
				"#":
					arena.tile_map.set_cell(cell, 1, Vector2i(1, 1))
					arena.solid_cells.append(cell)
				"/":
					arena.tile_map.set_cell(cell, SLOPE_UP_RIGHT[0], SLOPE_UP_RIGHT[1])
					arena.solid_cells.append(cell)
				"\\":
					arena.tile_map.set_cell(cell, SLOPE_UP_LEFT[0], SLOPE_UP_LEFT[1])
					arena.solid_cells.append(cell)
				".", " ":
					pass
				_:
					arena.marks[character] = cell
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


## Global position of a cell's centre.
func center(at: Vector2i) -> Vector2:
	return tile_map.to_global(tile_map.map_to_local(at))


## Instances an enemy standing in cell, registered with this arena's pathfinder.
## A radius above zero replaces the radius of its circle collision shape.
func spawn(scene_path: String, at: Vector2i, radius := 0.0) -> Enemy:
	var enemy: Enemy = load(scene_path).instantiate()
	enemy.debug_draw = false
	if radius > 0.0:
		set_body_radius(enemy, radius)
	add_child(enemy)
	# A level an earlier test left loaded frees every "storable" node when it
	# resets after a player death; arena enemies are not part of that level.
	enemy.remove_from_group("storable")
	enemy.global_position = pathfinder().standing_position(enemy.get_movement_profile(), at)
	manager.register_character(enemy)
	return enemy


## Gives an enemy that is not in the tree yet a circle of this radius (pixels,
## after the collision node's scale). The scene's shape resource is shared, so
## it is duplicated first.
static func set_body_radius(enemy: Enemy, radius: float) -> void:
	var collision: CollisionShape2D = enemy.get_node("CollisionShape2D")
	var shape := collision.shape.duplicate() as CircleShape2D
	shape.radius = radius / collision.scale.x
	collision.shape = shape


func is_solid(at: Vector2i) -> bool:
	return solid_cells.has(at)
