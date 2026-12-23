class_name FlagAboard
extends Node
## Child of a flag: it stands on the boat and goes wherever that goes.

@export var deck: LakeFloat

var _seat: Vector2

@onready var _flag: Checkpoint = get_parent()


func _ready() -> void:
	_seat = _flag.global_position - deck.global_position
	deck.placed.connect(_stand)


func _stand() -> void:
	var way := -1.0 if deck.up < 0.0 else 1.0
	var to := deck.global_position + Vector2(_seat.x, _seat.y * way)
	var jumps := _flag.global_position.distance_to(to) > LakeFloat.TILE
	_flag.global_position = to
	_flag.scale.y = way
	if jumps:
		_flag.reset_physics_interpolation()
