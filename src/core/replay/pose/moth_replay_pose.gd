class_name MothReplayPose
extends ReplayPose

const CLOCK_SCALE: float = 1000.0

var _cloud: MothCloud
var _copy: MothCloud


func _init(cloud: MothCloud) -> void:
	_cloud = cloud


func stride() -> int:
	return 1


func read(_textures: TextureTable) -> PackedInt32Array:
	return PackedInt32Array([roundi(_cloud.clock() * CLOCK_SCALE)])


func build_copy(root: Node2D) -> void:
	_copy = MothCloud.new()
	_copy.driven = true
	root.add_child(_copy)
	_copy.setup(_cloud.moth_count(), _cloud.spread())


func apply(values: PackedInt32Array, offset: int, _textures: TextureTable) -> void:
	_copy.seek(values[offset] / CLOCK_SCALE)
