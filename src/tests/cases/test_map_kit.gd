extends TrialsTest

const KITTED := {
	"res://levels/level01/Level01.tscn": "moonlit",
	"res://levels/level04/Level04.tscn": "dark_forest",
	"res://levels/level07/Level07.tscn": "foundry",
}
const CLASSIC := "res://levels/level02/Level02.tscn"


func _level(path: String) -> Node:
	var level := (load(path) as PackedScene).instantiate()
	get_tree().root.add_child(level)
	await physics_frames(4)
	return level


func _is_kit_art(texture: Texture2D, theme: String) -> bool:
	return texture.resource_path.begins_with("res://assets/sprites/kits/%s/" % theme)


func _free(level: Node) -> void:
	level.queue_free()
	await physics_frames(2)


func test_kitted_levels_wear_their_kit() -> void:
	for path in KITTED:
		var theme: String = KITTED[path]
		var level := await _level(path)
		check(MapKit.of(level) != null, "%s has a kit" % theme)
		var spikes := level.find_children("*", "Sprite2D", true, false).filter(func(node: Node) -> bool: return node.get_parent() is Node2D and node.get_parent().get_script() == preload("res://nodes/environment/traps/kit_spikes.gd"))
		check(not spikes.is_empty() and spikes.all(func(node: Sprite2D) -> bool: return _is_kit_art(node.texture, theme)), "%s spikes use kit art" % theme)
		var points := level.find_children("*", "Area2D", true, false).filter(func(node: Node) -> bool: return node is HookPoint and not node.is_fragile())
		check(points.all(func(node: HookPoint) -> bool: return _is_kit_art(node.get_node("Art/Rail").texture, theme)), "%s hook points use kit art" % theme)
		for flag: CheckpointFlag in level.find_children("*", "CheckpointFlag", true, false):
			check(flag.material == null, "%s checkpoint flag is replaced" % theme)
		await _free(level)


func test_unkitted_level_keeps_classic_art() -> void:
	var level := await _level(CLASSIC)
	check(MapKit.of(level) == null, "no kit for the level's backdrop")
	for flag: CheckpointFlag in level.find_children("*", "CheckpointFlag", true, false):
		check(flag.material is ShaderMaterial, "checkpoint keeps its shader flag")
	for point: HookPoint in level.find_children("*", "Area2D", true, false).filter(func(node: Node) -> bool: return node is HookPoint):
		check(not _is_kit_art(point.get_node("Art/Rail").texture, "moonlit"), "hook point keeps classic art")
		check(point.find_children("*", "KitPlate", true, false).is_empty(), "no back plates")
	await _free(level)
