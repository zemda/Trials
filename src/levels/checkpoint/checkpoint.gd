extends Area2D
class_name Checkpoint

signal checkpoint_activated(checkpoint: Checkpoint)

const REACH := Vector2(48.0, 64.0)

@export_storage var _is_active := false
@export_storage var _is_latest_checkpoint := false

@onready var _flag: CheckpointFlag = $Flag


func _init() -> void:
	add_to_group("checkpoints")


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func is_latest() -> bool:
	return _is_latest_checkpoint


func is_taken() -> bool:
	return _is_active


func pole_base_offset() -> Vector2:
	return (get_node("Flag") as CheckpointFlag).pole_base()


# a player moved on load is still reported at the old spot for a few physics ticks
func _on_body_entered(body: Node2D) -> void:
	if not body is Player or _is_active:
		return
	var offset := body.global_position - global_position
	if absf(offset.x) <= REACH.x and absf(offset.y) <= REACH.y:
		_activate()


func _activate() -> void:
	_is_active = true
	_is_latest_checkpoint = true
	checkpoint_activated.emit(self)
	_flag.light()


## the look of a flag whose state was put back from a saved run
func restore_look() -> void:
	if _is_latest_checkpoint:
		_flag.light()
	elif _is_active:
		_flag.dim()


func set_as_completed() -> void:
	_is_latest_checkpoint = false
	_is_active = true
	_flag.dim()
