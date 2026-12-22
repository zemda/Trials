extends TrialsTest

const VISTAS := "res://levels/depth/vista"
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


func test_sheets_are_stored_small() -> void:
	for file in DirAccess.get_files_at(VISTAS):
		if not file.ends_with(".tscn"):
			continue
		var vista := (load(VISTAS.path_join(file)) as PackedScene).instantiate()
		for plane: VistaPlane in vista.find_children("*", "VistaPlane", true, false):
			if plane.structure != null:
				var drawing := plane.structure.resource_path
				var place := drawing.get_basename() + Sheet.SUFFIX
				check(ResourceLoader.exists(place) and (load(place) as Sheet).source == FileAccess.get_md5(drawing), "%s has a stored sheet made from it, one run of its level makes it" % drawing)
		vista.free()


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
	check((ground.material is ShaderMaterial) == (depth.get_node_or_null("Skin") != null), "rock skin at quality %d" % quality)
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
