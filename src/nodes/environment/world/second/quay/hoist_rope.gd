extends Sprite2D
## the rope between what hangs from it and a wheel above

## how long it is where the piece starts
@export var length := 400.0

var _was := 0.0
var _is := 0.0

@onready var _piece := get_parent() as WreckPiece
@onready var _home := _piece.position.y


func _ready() -> void:
	# after the piece has moved
	process_physics_priority = 1
	_was = _home
	_is = _home


func _physics_process(_delta: float) -> void:
	_was = _is if absf(_piece.position.y - _is) < WreckPiece.JUMP else _piece.position.y
	_is = _piece.position.y


func _process(_delta: float) -> void:
	var long := length + lerpf(_was, _is, Engine.get_physics_interpolation_fraction()) - _home
	if long != region_rect.size.y:
		region_rect.size.y = long
		offset.y = -long
