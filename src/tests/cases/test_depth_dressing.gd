extends TrialsTest

const LEVELS: Array[String] = ["res://levels/level07/Level07.tscn", "res://levels/level08/Level08.tscn"]


func _dressed(path: String, quality: int) -> Node:
	var level := (load(path) as PackedScene).instantiate()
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
	var level := await _dressed(LEVELS[1], DepthQuality.OFF)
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
	var ground := level.get_node("Map/base") as TileMapLayer
	check(ground.get_child_count() == 0, "quality %d adds nothing under the tilemap" % quality)
	check((ground.material is ShaderMaterial) == (quality == DepthQuality.FULL), "rock skin only on full (quality %d)" % quality)
	check(depth.find_children("*", "CollisionObject2D", true, false).is_empty(), "quality %d adds no bodies or areas" % quality)
	check(depth.get_node("BackWall").visible and depth.get_node("Thickness").visible, "quality %d draws the wall and the thickness" % quality)
	check((depth.get_node_or_null("Drips") != null) == (quality == DepthQuality.FULL), "air only on full (quality %d)" % quality)
	await _free(level)


func test_quality_setting_is_stored() -> void:
	var before := GameOptions.depth_quality()
	check(before == GameOptions.default_depth_quality(), "full on desktop by default")
	GameOptions.set_depth_quality(DepthQuality.OFF)
	check(GameOptions.depth_quality() == DepthQuality.OFF, "a saved value comes back")
	GameOptions.set_depth_quality(before)
