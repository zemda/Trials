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
static func create(parent: Node, rows: Array, origin := Vector2i.ZERO, offset := Vector2.ZERO,
		background := false) -> NavArena:
	var arena := NavArena.new()
	arena.name = "NavArena"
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
func spawn(scene_path: String, at: Vector2i) -> Enemy:
	var enemy: Enemy = load(scene_path).instantiate()
	enemy.debug_draw = false
	add_child(enemy)
	enemy.global_position = pathfinder().standing_position(enemy.get_movement_profile(), at)
	manager.register_character(enemy)
	return enemy


func is_solid(at: Vector2i) -> bool:
	return solid_cells.has(at)
