class_name ReplayPose
extends RefCounted

const POS_SCALE: float = 8.0


func stride() -> int:
	return 0


func write(_row: PackedInt32Array, _at: int, _names: NameTable) -> void:
	pass


func build_copy(_root: Node2D) -> void:
	pass


func apply(_rows: PackedInt32Array, _at: int, _names: NameTable) -> void:
	pass


## for a copy that moves by itself between the samples, the others are given each row once
func play(_part: RecordingPart, _track: RecordedTrack, _at: float) -> bool:
	return false
