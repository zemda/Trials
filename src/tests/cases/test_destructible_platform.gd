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


func test_a_paused_game_does_not_crumble() -> void:
	var tiles = await _crumbling_platform(0.5)
	GameManager.pause_game()
	for frame in 180:
		await get_tree().process_frame
	check(_tiles_left(tiles) == LENGTH, "%d of %d tiles fell while the game was paused" % [LENGTH - _tiles_left(tiles), LENGTH])
	GameManager.resume_game()
	await physics_frames(120)
	check(_tiles_left(tiles) == 0, "the platform did not finish crumbling after the pause")


func test_the_shake_does_not_move_the_floor_under_the_player() -> void:
	var tiles = await _crumbling_platform(3.0)
	await physics_frames(5)
	var start_y := player().global_position.y
	var off_floor := 0
	var widest_bob := 0.0
	for tick in 90:
		await get_tree().physics_frame
		if not player().is_on_floor():
			off_floor += 1
		widest_bob = maxf(widest_bob, absf(player().global_position.y - start_y))
	check(_tiles_left(tiles) == LENGTH, "the platform crumbled before the check ended")
	check(off_floor == 0, "the player lost the floor on %d of 90 ticks standing still on a shaking platform" % off_floor)
	check(widest_bob < 0.01, "the player bobbed %.2f px standing still on a shaking platform" % widest_bob)


func test_a_fallen_tile_starts_where_the_tile_was() -> void:
	var tiles = await _crumbling_platform(0.55)
	var left_edge: float = tiles.global_position.x
	await physics_frames(36)
	var sprites := get_tree().get_nodes_in_group("debris").filter(func(n: Node) -> bool: return n is Sprite2D)
	check(not sprites.is_empty(), "no tile fell")
	if not sprites.is_empty():
		check(is_equal_approx(sprites[0].global_position.x, left_edge), "the fallen tile started at x %.1f, not at %.1f" % [sprites[0].global_position.x, left_edge])
