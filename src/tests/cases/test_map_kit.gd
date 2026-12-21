extends TrialsTest

const KITTED := {
	"res://levels/level01/Level01.tscn": "moonlit",
	"res://levels/level02/Level02.tscn": "sky_dusk",
	"res://levels/level03/Level03.tscn": "sunset_coast",
	"res://levels/level04/Level04.tscn": "dark_forest",
	"res://levels/level05/Level05.tscn": "night",
	"res://levels/level06/Level06.tscn": "storm",
	"res://levels/level07/Level07.tscn": "foundry",
	"res://levels/level08/Level08.tscn": "sky_dawn",
	"res://levels/level09/Level09.tscn": "crystal_grotto",
	"res://levels/level10/Level10.tscn": "canyon",
	"res://levels/level11/Level11.tscn": "ice_cavern",
	"res://levels/level12/Level12.tscn": "summit",
}
const FULL_KITS: Array[String] = ["cinderdeep", "pale_chapel", "ossuary", "belfry"]
const KIT_KEYS: Array[StringName] = [&"chain_anchor", &"chain_link", &"hook_mount", &"teleport_frame", &"exit_portal", &"checkpoint", &"checkpoint_glow", &"hook_rail", &"hook_cap", &"crate", &"rail_body", &"rail_wheel", &"hook_rail_fragile", &"hook_cap_fragile", &"spring_base", &"spring_coil", &"spring_pad", &"crusher_shell", &"rail_cap", &"gate_tile", &"bridge_tile", &"gate_housing", &"plate_housing", MapKit.LANTERN, MapKit.LUMEN, MapKit.VENT, MapKit.WELL, MapKit.BOLT, MapKit.RECALL_MARK]
const OBJECTS := "res://levels/level11/Level11.tscn"


func _level(path: String, map_theme: BackgroundTheme = null) -> Node:
	var level := (load(path) as PackedScene).instantiate()
	if map_theme != null:
		level.get_node("Background").map_theme = map_theme
	get_tree().root.add_child(level)
	await physics_frames(4)
	return level


func _is_kit_art(texture: Texture2D, theme: String) -> bool:
	return texture.resource_path.begins_with("res://assets/sprites/kits/%s/" % theme)


func _wears_kit(object: Node, theme: String) -> bool:
	return object.find_children("*", "", true, false).any(func(node: Node) -> bool: return node.get("texture") is Texture2D and _is_kit_art(node.texture, theme))


func _free(level: Node) -> void:
	level.queue_free()
	await physics_frames(2)


func test_kitted_levels_wear_their_kit() -> void:
	for path in KITTED:
		var theme: String = KITTED[path]
		var level := await _level(path)
		check(MapKit.of(level) != null, "%s has a kit" % theme)
		var spikes := level.find_children("*", "Sprite2D", true, false).filter(func(node: Node) -> bool: return node.get_parent().get_children().any(func(child: Node) -> bool: return child is KitDress and child.depth_plate))
		check(not spikes.is_empty() and spikes.all(func(node: Sprite2D) -> bool: return not _is_kit_art(node.texture, theme) and node.get_parent().get_children().any(func(child: Node) -> bool: return child is KitPlate)), "%s spikes keep the classic look with depth plates" % theme)
		check(spikes.all(func(node: Sprite2D) -> bool: return node.get_parent().get_children().all(func(child: Node) -> bool: return not child is KitPlate or child.z_index < node.z_index)), "%s spike plates draw behind the spikes" % theme)
		var points := level.find_children("*", "Area2D", true, false).filter(func(node: Node) -> bool: return node is HookPoint and not node.is_fragile())
		check(points.all(func(node: HookPoint) -> bool: return _is_kit_art(node.get_node("Art/Rail").texture, theme)), "%s hook points use kit art" % theme)
		for flag: CheckpointFlag in level.find_children("*", "CheckpointFlag", true, false):
			check(flag.material == null, "%s checkpoint flag is replaced" % theme)
		await _free(level)


func test_unkitted_level_keeps_classic_art() -> void:
	var level := await _level(OBJECTS, ThemeFiles.named("cave"))
	check(MapKit.of(level) == null, "no kit for the level's backdrop")
	for flag: CheckpointFlag in level.find_children("*", "CheckpointFlag", true, false):
		check(flag.material is ShaderMaterial, "checkpoint keeps its shader flag")
	for point: HookPoint in level.find_children("*", "Area2D", true, false).filter(func(node: Node) -> bool: return node is HookPoint):
		check(not _is_kit_art(point.get_node("Art/Rail").texture, "moonlit"), "hook point keeps classic art")
		check(not point.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is KitPlate), "no back plates")
	for object: Node in _objects(level):
		check(not _wears_kit(object, "ice_cavern"), "%s keeps classic art" % object.name)
	await _free(level)


func _objects(level: Node) -> Array[Node]:
	return level.find_children("*", "", true, true).filter(func(node: Node) -> bool: return node is Spring or node is SwitchBarrier or node is SwitchPlate or node is Crusher)


func test_simple_objects_wear_the_kit() -> void:
	var level := await _level(OBJECTS)
	var objects := _objects(level)
	check(objects.any(func(node: Node) -> bool: return node is Crusher) and objects.any(func(node: Node) -> bool: return node is Spring), "level has themed objects")
	for object in objects:
		check(_wears_kit(object, "ice_cavern"), "%s wears kit art" % object.name)
	await _free(level)


func test_kit_hangs_on_the_backdrop_theme() -> void:
	for path in KITTED:
		var level := await _level(path)
		check(MapKit.of(level) == level.get_node("Background").map_theme.kit, "%s kit comes from its theme" % KITTED[path])
		await _free(level)
	check(ThemeFiles.named("cave").kit == null, "theme without kit stays classic")


func test_block_like_objects_fill_with_the_block_skin() -> void:
	for path in ["res://levels/level03/Level03.tscn", "res://levels/level05/Level05.tscn"]:
		var level := await _level(path)
		var fill := MapKit.of(level).block_skin.fill
		var tiles := level.find_children("*", "TileMapLayer", true, false).filter(func(node: Node) -> bool: return node.name == &"base")
		var sprites := level.find_children("Sprite2D", "Sprite2D", true, false).filter(func(node: Node) -> bool: return node.get_parent() is CrackedBlock or node.get_parent().name == &"Body")
		check(not tiles.is_empty() or not sprites.is_empty(), "%s has platforms or blocks" % path)
		for item: CanvasItem in tiles + sprites:
			var material := item.material as ShaderMaterial
			check(material != null and material.get_shader_parameter("fill") == fill, "%s shows the block fill" % item.get_path())
		await _free(level)


func test_block_fill_sticks_to_moving_blocks() -> void:
	var level := await _level("res://levels/level02/Level02.tscn")
	var platforms := level.find_children("*", "MovingPlatform", true, false)
	check(not platforms.is_empty(), "level has moving platforms")
	for platform: MovingPlatform in platforms:
		var base := platform.get_node("base") as TileMapLayer
		var material := base.material as ShaderMaterial
		check(material != null, "%s is skinned" % platform.name)
		var code := material.shader.code
		check(code.contains("VERTEX") and not code.contains("MODEL_MATRIX") and not code.contains("CANVAS_MATRIX"), "%s samples its fill in local space" % platform.name)
	await _free(level)


func test_phase_blocks_fill_with_the_block_skin() -> void:
	var level := await _level("res://levels/level09/Level09.tscn")
	var blocks := level.find_children("*", "PhaseBlock", true, false)
	check(not blocks.is_empty(), "level has phase blocks")
	for block: PhaseBlock in blocks:
		var art := block.get_child(-1) as NinePatchRect
		var material := art.material as ShaderMaterial
		check(material != null and material.get_shader_parameter("fill") == MapKit.of(level).block_skin.fill, "%s shows the block fill" % block.name)
	await _free(level)
	level = await _level("res://levels/level09/Level09.tscn", ThemeFiles.named("cave"))
	for block: PhaseBlock in level.find_children("*", "PhaseBlock", true, false):
		check((block.get_child(-1) as NinePatchRect).material == null, "classic phase block stays plain")
	await _free(level)


func test_full_themes_dress_every_key() -> void:
	for theme_name in FULL_KITS:
		var theme := load("res://levels/background/themes/%s.tres" % theme_name) as BackgroundTheme
		check(theme.depth_scene != null and theme.foreground != null, "%s brings its depth and foreground" % theme_name)
		check(theme.kit.block_skin != null and theme.kit.block_skin.lip != null and theme.kit.block_skin.under != null, "%s skins its blocks" % theme_name)
		for key in KIT_KEYS:
			check(theme.kit.has(key) and _is_kit_art(theme.kit.textures[key], theme_name), "%s has its own art for %s" % [theme_name, key])
