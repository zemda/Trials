extends Area2D
class_name Checkpoint

signal checkpoint_activated(checkpoint: Checkpoint)

const GROUP := &"checkpoints"
## how far past its catch he may be reported and still count
const SLACK := Vector2(35.0, 46.0)

@export_storage var _is_active := false
@export_storage var _is_latest_checkpoint := false

@onready var _flag: CheckpointFlag = $Flag
@onready var _catch: CollisionShape2D = $CollisionShape2D


func _init() -> void:
	add_to_group(GROUP)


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
	var reach := (_catch.shape as RectangleShape2D).size / 2.0 + SLACK
	var offset := (body.global_position - _catch.global_position).abs()
	if offset.x <= reach.x and offset.y <= reach.y:
		take()


func take() -> void:
	_is_active = true
	_is_latest_checkpoint = true
	checkpoint_activated.emit(self)
	_flag.light()


## as if he had never been there
func forget() -> void:
	_is_latest_checkpoint = false
	_is_active = false
	_flag.rest()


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
