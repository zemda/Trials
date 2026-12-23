class_name WoundDrum
extends Sprite2D
## winds up the rope of the piece it draws in

@export var draws: WreckPiece
## px of rope one turn takes up
@export var girth := 54.0

var _from := 0.0


func _ready() -> void:
	_from = draws.position.x


func _process(_delta: float) -> void:
	rotation = TAU * (draws.position.x - _from) / girth
