extends "res://tests/cases/grapple_test.gd"
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=destructible_platform

const PLATFORM_SCENE := preload("res://nodes/environment/world/destructible_platform/DestructiblePlatform.tscn")
const LENGTH := 4
const TILE_GONE_AT_TICK := [34, 43, 52, 61]


func _crumbling_platform(destruction_time: float) -> TileMapLayer:
	await build_arena()
	fill(-40, 14, 40, 14)
	await physics_frames(3)
	var platform: DestructiblePlatform = PLATFORM_SCENE.instantiate()
	platform.platform_length = LENGTH
	platform.destruction_time = destruction_time
	platform.tile_fall_delay = 0.15
	platform.position = ARENA_ORIGIN + Vector2(0, 120)
	level.add_child(platform)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(8, 100), 0)
	for tick in 60:
		await get_tree().physics_frame
		if platform.is_crumbling():
			break
	return platform.get_node("base")


func _tiles_left(tiles) -> int:
	return tiles.get_used_cells().size() if is_instance_valid(tiles) else 0


func test_tiles_fall_on_the_same_ticks_at_any_frame_rate() -> void:
	var tiles = await _crumbling_platform(0.55)
	var gone_at: Array[int] = []
	for tick in 120:
		await get_tree().physics_frame
		while gone_at.size() < LENGTH - _tiles_left(tiles):
			gone_at.append(tick)
	check(gone_at == TILE_GONE_AT_TICK, "tiles fell on ticks %s, at 60 fps on %s" % [gone_at, TILE_GONE_AT_TICK])
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))


func test_a_fallen_tile_starts_where_the_tile_was() -> void:
	var tiles = await _crumbling_platform(0.55)
	var left_edge: float = tiles.global_position.x
	await physics_frames(36)
	var sprites := get_tree().get_nodes_in_group("debris").filter(func(n: Node) -> bool: return n is Sprite2D)
	check(not sprites.is_empty(), "no tile fell")
	if not sprites.is_empty():
		check(is_equal_approx(sprites[0].global_position.x, left_edge), "the fallen tile started at x %.1f, not at %.1f" % [sprites[0].global_position.x, left_edge])
