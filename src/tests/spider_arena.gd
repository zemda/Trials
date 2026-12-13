extends RefCounted
## A tile arena from rows of text ('#' solid, other letters mark empty cells), in its own world unless a level to join is given.

const TILE_MAP_SCENE := "res://levels/level_tile_map.tscn"
const SPIDER := preload("res://nodes/enemy/spider/Spider.tscn")
const TILE := 16.0

var holder: Node
var map: TileMapLayer
var marks := {}
var origin := Vector2i.ZERO


func _init(test: Node, rows: Array, at := Vector2i.ZERO, level: Node = null) -> void:
	origin = at
	if level == null:
		var world := SubViewport.new()
		world.world_2d = World2D.new()
		world.disable_3d = true
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		test.add_child(world)
		holder = world
	else:
		holder = Node2D.new()
		level.add_child(holder)
	map = load(TILE_MAP_SCENE).instantiate()
	map.clear()
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var cell := origin + Vector2i(x, y)
			match row[x]:
				"#":
					map.set_cell(cell, 1, Vector2i(1, 1))
				".", " ":
					pass
				_:
					marks[row[x]] = cell
	holder.add_child(map)


## The point on the top, bottom, left or right face of a marked cell, or of a cell counted from the arena's origin.
func face(at: Variant, side: Vector2) -> Vector2:
	var cell: Vector2i = marks[at] if at is String else origin + at
	var center := (Vector2(cell) + Vector2(0.5, 0.5)) * TILE
	return map.to_global(center + side * TILE * 0.5)


func spawn(at: Vector2, settings := {}) -> Spider:
	var spider: Spider = SPIDER.instantiate()
	for key in settings:
		spider.set(key, settings[key])
	holder.add_child(spider)
	spider.global_position = at
	return spider


func is_solid(point: Vector2) -> bool:
	return map.get_cell_source_id(map.local_to_map(map.to_local(point))) != -1


## How far a point is inside the solid tiles: its distance to the nearest face of its cell that borders an empty cell (0 outside).
func depth(point: Vector2) -> float:
	var local := map.to_local(point)
	var cell := map.local_to_map(local)
	if map.get_cell_source_id(cell) == -1:
		return 0.0
	var inside := local - Vector2(cell) * TILE
	var deepest := INF
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if map.get_cell_source_id(cell + side) != -1:
			continue
		var gap: float = inside.x if side == Vector2i.LEFT else (TILE - inside.x if side == Vector2i.RIGHT else (inside.y if side == Vector2i.UP else TILE - inside.y))
		deepest = minf(deepest, gap)
	return deepest


func dispose() -> void:
	if is_instance_valid(holder):
		holder.queue_free()
