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
		var own_spikes := MapKit.of(level).has(&"spikes")
		check(not spikes.is_empty() and spikes.all(func(node: Sprite2D) -> bool: return _is_kit_art(node.texture, theme) == own_spikes and node.get_parent().get_children().any(func(child: Node) -> bool: return child is KitPlate)), "%s spikes wear their kit art, or the classic look without one, with depth plates" % theme)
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
