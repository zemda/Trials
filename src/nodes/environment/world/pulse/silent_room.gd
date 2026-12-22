class_name SilentRoom
extends Node2D
## no heart beats while he is in here

const CELL := 16.0

## in tiles, centred on the node
@export var size := Vector2i(10, 6)

@onready var _player: Player = GameManager.get_player()


func _enter_tree() -> void:
	add_to_group(Heartbeat.HUSHES)


func is_here() -> bool:
	var extent := Vector2(size) * CELL
	return Rect2(global_position - extent / 2.0, extent).has_point(_player.body_rect().get_center())
