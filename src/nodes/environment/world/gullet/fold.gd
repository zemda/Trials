class_name Fold
extends Gamble
## a pocket of the throat over the way: its two lights blink in turn, it swallows him on or burps him back

## how far the lips hang over to the side that is lit
const LEAN := 0.34

@onready var _left: Node2D = $Left
@onready var _right: Node2D = $Right
@onready var _left_light: Node2D = $Left/Light
@onready var _right_light: Node2D = $Right/Light


func _point(lean: float) -> void:
	_left.rotation = -lean * LEAN
	_right.rotation = -lean * LEAN
	_left_light.visible = lean < 0.0
	_right_light.visible = lean >= 0.0


func _seat() -> Vector2:
	return global_position + Vector2(0.0, mouth.y * TILE / 2.0)


# only who comes back has something between his teeth
func _throw(way: GambleWay) -> void:
	if way == _ahead:
		mark = null
	super(way)
