class_name ReplayPose
extends RefCounted

const POS_SCALE: float = 8.0


func stride() -> int:
	return 0


func read(_textures: TextureTable) -> PackedInt32Array:
	return PackedInt32Array()


func build_copy(_root: Node2D) -> void:
	pass


func apply(_values: PackedInt32Array, _offset: int, _textures: TextureTable) -> void:
	pass
