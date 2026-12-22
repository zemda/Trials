class_name SeenStone
extends Node2D
## The part of the giant that never moves: it only shows whether he looks its way.

## s until the stone has gone dark
const FADE := 0.3

@export var stones: Array[Sprite2D] = []
## what counts as its middle, at his own height
@export var middle := 0.0
## how bright it gets, less than the hands so that they and he stand out before it
@export_range(0.0, 1.0) var most := 0.45

var _gaze: PlayerGaze
var _player: Player
var _look := 0.0


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()


func _process(delta: float) -> void:
	var seen := _gaze.sees(Vector2(to_global(Vector2(middle, 0.0)).x, _player.global_position.y))
	_look = move_toward(_look, most if seen else 0.0, delta / FADE)
	for stone in stones:
		stone.set_instance_shader_parameter(GiantHand.LOOK, _look)
		stone.set_instance_shader_parameter(GiantHand.EYES, _gaze.eyes())
