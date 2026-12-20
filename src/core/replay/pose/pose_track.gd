class_name PoseTrack
extends RefCounted

var path: String = ""
var stride: int = 0
var values: PackedInt32Array = PackedInt32Array()


func sample_count() -> int:
	return values.size() / stride if stride > 0 else 0
