class_name StormBough
extends StrikeLook
## a bough grows out of its trunk on whichever side it has struck

## px from its middle to the trunk
@export var reach := 64.0

@onready var _art: Sprite2D = $Art


func _turn_to(strike: int) -> void:
	var side := -signf(_piece.travel.x) * (1.0 if strike % 2 == 0 else -1.0)
	_art.position.x = -side * reach
	_art.scale.x = side
	_art.frame = (strike + _piece.get_index()) % _art.vframes
