class_name FlagPicture
extends Node2D
## A flag as it looks from the other hall.

@export var flag: Checkpoint

var _look := CheckpointFlag.Look.INACTIVE
var _art: CheckpointFlag


func _ready() -> void:
	var fresh := (load(flag.scene_file_path) as PackedScene).instantiate()
	_art = fresh.get_node(^"Flag")
	fresh.remove_child(_art)
	fresh.free()
	add_child(_art)


func _process(_delta: float) -> void:
	var look := CheckpointFlag.Look.ACTIVE if flag.is_latest() else CheckpointFlag.Look.COMPLETED if flag.is_taken() else CheckpointFlag.Look.INACTIVE
	if look == _look:
		return
	_look = look
	if look == CheckpointFlag.Look.ACTIVE:
		_art.light()
	elif look == CheckpointFlag.Look.COMPLETED:
		_art.dim()
