extends TrialsTest

const LEVELS: Array[String] = [
	"res://levels/level01/Level01.tscn",
	"res://levels/level02/Level02.tscn",
	"res://levels/level03/Level03.tscn",
	"res://levels/level04/Level04.tscn",
	"res://levels/level05/Level05.tscn",
	"res://levels/level06/Level06.tscn",
	"res://levels/level07/Level07.tscn",
	"res://levels/level08/Level08.tscn",
	"res://levels/level09/Level09.tscn",
	"res://levels/level10/Level10.tscn",
	"res://levels/level11/Level11.tscn",
	"res://levels/level12/Level12.tscn",
]


func _dressed(path: String, quality: int) -> Node:
	var level := (load(path) as PackedScene).instantiate()
	DepthSpawner.spawn(level)
	(level.get_node("Depth") as DepthDressing).quality_override = quality
	var started := Time.get_ticks_usec()
	get_tree().root.add_child(level)
	metric("%s_ready_ms_quality_%d" % [path.get_file().get_basename(), quality], (Time.get_ticks_usec() - started) / 1000.0)
	await physics_frames(12)
	return level


func _free(level: Node) -> void:
	level.queue_free()
	await physics_frames(2)


func test_off_leaves_the_classic_level() -> void:
	var level := await _dressed(LEVELS[7], DepthQuality.OFF)
	var ground := level.get_node("Map/base") as TileMapLayer
	check(level.get_node_or_null("Depth") == null, "no dressing left in the tree")
	check(ground.get_child_count() == 0 and ground.material == null, "the tilemap is untouched")
	await _free(level)


func test_simple_and_full_dress_without_collision() -> void:
	for path in LEVELS:
		for quality in [DepthQuality.SIMPLE, DepthQuality.FULL]:
			await _check_dressed(path, quality)


func _check_dressed(path: String, quality: int) -> void:
	var level := await _dressed(path, quality)
	var depth := level.get_node("Depth")
	var waited := 0
	while waited < 600 and not depth.find_children("*", "CanvasItem", true, false).all(func(layer: Node) -> bool: return not layer.has_method("build") or (layer as CanvasItem).visible):
		await physics_frames(1)
		waited += 1
	var ground := level.get_node("Map/base") as TileMapLayer
	check(ground.get_child_count() == 0, "quality %d adds nothing under the tilemap" % quality)
	check((ground.material is ShaderMaterial) == (depth.get_node_or_null("Skin") != null and quality == DepthQuality.FULL), "rock skin only on full (quality %d)" % quality)
	check(depth.find_children("*", "CollisionObject2D", true, false).is_empty(), "quality %d adds no bodies or areas" % quality)
	check(depth.get_node("Thickness").visible, "quality %d draws the thickness" % quality)
	check(get_tree().get_nodes_in_group(DepthDressing.FULL_ONLY).any(depth.is_ancestor_of) == (quality == DepthQuality.FULL), "air only on full (quality %d)" % quality)
	var name := path.get_file().get_basename()
	var pieces := depth.get_node("ForegroundSet").find_children("*", "ForegroundFade", true, false).size()
	metric("%s_foreground_pieces_quality_%d" % [name, quality], pieces)
	check(pieces > 0, "%s has a foreground at quality %d" % [name, quality])
	for layer in depth.get_node("ForegroundSet").find_children("*", "PropLayer", true, false):
		if (layer as PropLayer).rules.any(func(rule: PropRule) -> bool: return rule is SurfaceRule):
			check(is_equal_approx((layer as PropLayer).depth_scale, 1.0), "%s: %s sits on tiles, so it has no parallax" % [name, layer.name])
	await _free(level)


func test_foreground_fades_over_hazards_and_hooks() -> void:
	var level := Node2D.new()
	var hazard := StaticBody2D.new()
	hazard.collision_layer = PhysicsLayers.mask_of(PhysicsLayers.HAZARDS)
	hazard.position = Vector2(100, 20)
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	hazard.add_child(shape)
	level.add_child(hazard)
	var hook := Node2D.new()
	hook.add_to_group(&"Hookable")
	hook.position = Vector2(300, 20)
	level.add_child(hook)
	var over_hazard := ForegroundFade.new()
	over_hazard.position = Vector2(100, 0)
	var over_hook := ForegroundFade.new()
	over_hook.position = Vector2(300, 0)
	var clear := ForegroundFade.new()
	clear.position = Vector2(200, 0)
	var over_tiles := ForegroundFade.new()
	over_tiles.position = Vector2(500, 0)
	var ground := TileMapLayer.new()
	ground.tile_set = TileSet.new()
	ground.tile_set.add_physics_layer()
	ground.tile_set.tile_size = Vector2i(16, 16)
	var source := TileSetAtlasSource.new()
	source.texture = PlaceholderTexture2D.new()
	source.texture_region_size = Vector2i(16, 16)
	source.create_tile(Vector2i.ZERO)
	ground.tile_set.add_source(source, 0)
	ground.set_cell(Vector2i(31, 1), 0, Vector2i.ZERO)
	level.add_child(ground)
	var watch := ForegroundWatch.new()
	watch.level = level
	level.add_child(watch)
	var under_tiles := ForegroundFade.new()
	under_tiles.position = Vector2(504, 32)
	for piece in [over_hazard, over_hook, clear, over_tiles, under_tiles]:
		piece.watch = watch
		level.add_child(piece)
	get_tree().root.add_child(level)
	await physics_frames(2)
	check(over_hazard.is_covered(), "a piece over a hazard fades")
	check(over_hook.is_covered(), "a piece over a hook point fades")
	check(over_tiles.is_covered(), "a piece over solid tiles fades")
	check(not clear.is_covered(), "a piece over nothing stays solid")
	check(not under_tiles.is_covered(), "a piece hanging from a tile stays solid")
	await _free(level)


func test_ground_pieces_keep_off_hazard_cells_and_the_exit() -> void:
	var level := Node2D.new()
	var ground := TileMapLayer.new()
	ground.tile_set = TileSet.new()
	ground.tile_set.add_physics_layer()
	ground.tile_set.tile_size = Vector2i(16, 16)
	var source := TileSetAtlasSource.new()
	source.texture = PlaceholderTexture2D.new()
	source.texture_region_size = Vector2i(16, 16)
	source.create_tile(Vector2i.ZERO)
	ground.tile_set.add_source(source, 0)
	for x in 60:
		for y in range(10, 14):
			ground.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	level.add_child(ground)
	var spike := StaticBody2D.new()
	spike.collision_layer = PhysicsLayers.mask_of(PhysicsLayers.HAZARDS)
	spike.position = Vector2(20.5, 9.8) * 16.0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(10, 4)
	spike.add_child(shape)
	level.add_child(spike)
	var exit := Area2D.new()
	exit.add_to_group(ForegroundWatch.EXIT_GROUP)
	exit.position = Vector2(45.5, 8.0) * 16.0
	var ring := CollisionShape2D.new()
	ring.shape = CircleShape2D.new()
	(ring.shape as CircleShape2D).radius = 20.0
	exit.add_child(ring)
	level.add_child(exit)
	var watch := ForegroundWatch.new()
	watch.level = level
	level.add_child(watch)
	get_tree().root.add_child(level)
	await physics_frames(2)
	var context := DepthContext.new()
	context.ground = ground
	context.grid = SolidGrid.from_layer(ground, 4)
	context.watch = watch
	var rule := SurfaceRule.new()
	rule.scene = preload("res://levels/depth/foreground/chapel_shards.tscn")
	rule.side = SurfaceRule.Side.ON_GROUND
	var layer := PropLayer.new()
	layer.rules = [rule]
	level.add_child(layer)
	await layer.build(context)
	var pieces := layer.find_children("*", "ForegroundFade", true, false)
	var kept_clear: Array[Rect2] = [Rect2(320, 144, 16, 16), Rect2(704, 96, 48, 64)]
	check(pieces.size() > 20, "the open ground still gets pieces (%d)" % pieces.size())
	for piece: ForegroundFade in pieces:
		var covered := piece.global_transform * piece.area
		check(not kept_clear.any(func(cell: Rect2) -> bool: return cell.intersects(covered)), "piece at cell %d stays off the spike's cell and the exit" % int(piece.position.x / 16.0))
	await _free(level)


func test_wide_pieces_stay_inside_their_surface() -> void:
	var ground := TileMapLayer.new()
	ground.tile_set = TileSet.new()
	ground.tile_set.tile_size = Vector2i(16, 16)
	var source := TileSetAtlasSource.new()
	source.texture = PlaceholderTexture2D.new()
	source.texture_region_size = Vector2i(16, 16)
	source.create_tile(Vector2i.ZERO)
	ground.tile_set.add_source(source, 0)
	for x in 30:
		ground.set_cell(Vector2i(x, 5), 0, Vector2i.ZERO)
		ground.set_cell(Vector2i(x, 14), 0, Vector2i.ZERO)
	get_tree().root.add_child(ground)
	var context := DepthContext.new()
	context.ground = ground
	context.grid = SolidGrid.from_layer(ground, 4)
	var rule := SurfaceRule.new()
	rule.scene = preload("res://levels/depth/foreground/foundry_pipe.tscn")
	rule.half_span = 5
	var layer := PropLayer.new()
	layer.rules = [rule]
	get_tree().root.add_child(layer)
	await layer.build(context)
	var pieces := layer.find_children("*", "ForegroundFade", true, false)
	check(pieces.size() == 2, "a 30 cell ceiling holds two 11 cell pieces (%d)" % pieces.size())
	for piece: ForegroundFade in pieces:
		var covered := piece.global_transform * piece.area
		check(covered.position.x >= 0.0 and covered.end.x <= 480.0, "piece at %d stays under the ceiling" % int(piece.position.x))
	for node: Node in [layer, ground]:
		node.queue_free()
	await physics_frames(2)


func test_two_layers_can_share_one_prop_rule() -> void:
	var ground := TileMapLayer.new()
	ground.tile_set = TileSet.new()
	ground.tile_set.tile_size = Vector2i(16, 16)
	var source := TileSetAtlasSource.new()
	source.texture = PlaceholderTexture2D.new()
	source.texture_region_size = Vector2i(16, 16)
	source.create_tile(Vector2i.ZERO)
	ground.tile_set.add_source(source, 0)
	for x in 12:
		ground.set_cell(Vector2i(x, 5), 0, Vector2i.ZERO)
		ground.set_cell(Vector2i(x, 14), 0, Vector2i.ZERO)
	get_tree().root.add_child(ground)
	var context := DepthContext.new()
	context.ground = ground
	context.grid = SolidGrid.from_layer(ground, 4)
	var rule := SurfaceRule.new()
	rule.scene = preload("res://levels/depth/props/chain.tscn")
	var layers: Array[PropLayer] = []
	for i in 2:
		var layer := PropLayer.new()
		layer.rules = [rule]
		get_tree().root.add_child(layer)
		layers.append(layer)
	await layers[0].build(context)
	await layers[1].build(context)
	check(layers[0].get_child_count() > 0, "the first layer places props")
	check(layers[0].get_child_count() == layers[1].get_child_count(), "both layers place the same props from one rule")
	for node: Node in layers + [ground]:
		node.queue_free()
	await physics_frames(2)


func test_clouds_drift_the_same_at_any_frame_rate() -> void:
	var layers: Array[ViewEdgeLayer] = []
	for steps in [1, 8]:
		var layer := ViewEdgeLayer.new()
		layer.piece_scene = load("res://levels/depth/foreground/sky_wisp.tscn")
		layer.count = 3
		get_tree().root.add_child(layer)
		for i in steps:
			layer._process(1.0 / steps)
		layers.append(layer)
	for i in 3:
		check(layers[0].get_child(i).position.is_equal_approx(layers[1].get_child(i).position), "cloud %d lands on the same spot" % i)
	for layer in layers:
		layer.free()


func test_quality_setting_is_stored() -> void:
	var before := GameOptions.depth_quality()
	check(before == GameOptions.default_depth_quality(), "full on desktop by default")
	GameOptions.set_depth_quality(DepthQuality.OFF)
	check(GameOptions.depth_quality() == DepthQuality.OFF, "a saved value comes back")
	GameOptions.set_depth_quality(before)


func test_depth_comes_from_the_map_theme_unless_the_level_has_its_own() -> void:
	var plain := (load(LEVELS[0]) as PackedScene).instantiate()
	var theme := (plain.get_node("Background") as Background).map_theme
	check(plain.get_node_or_null("Depth") == null, "level 1 carries no depth of its own")
	DepthSpawner.spawn(plain)
	check(plain.get_node("Depth").scene_file_path == theme.depth_scene.resource_path, "level 1 gets the depth of its theme")
	check(plain.get_node("Depth/ForegroundSet").scene_file_path == theme.foreground.resource_path, "level 1 gets the foreground of its theme")
	plain.free()
	var own := (load(LEVELS[4]) as PackedScene).instantiate()
	var depth := own.get_node("Depth")
	DepthSpawner.spawn(own)
	check(own.get_node("Depth") == depth, "level 5 keeps its own depth")
	own.free()
