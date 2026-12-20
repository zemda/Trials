class_name ReplayPose
extends RefCounted

const POS_SCALE: float = 8.0


static func for_node(real: Node2D) -> ReplayPose:
	if real is Spider:
		return SpiderReplayPose.new(real as Spider)
	if real is Enemy:
		var rig := real.get_node_or_null("Rig") as Node2D
		if rig != null:
			return RigReplayPose.new(rig)
	return null


func stride() -> int:
	return 0


func read(_textures: TextureTable) -> PackedInt32Array:
	return PackedInt32Array()


func build_copy(_root: Node2D) -> void:
	pass


func apply(_values: PackedInt32Array, _offset: int, _textures: TextureTable) -> void:
	pass
