class_name CatWatch
extends Sprite2D
## A cat that turns its head after him, looks up when he hangs above it and blinks.

const SIDES := 3
const UP := 3
const LIDS := 4
const TURNS := 80.0
const STEEP := 1.6
const BLINK := 0.12
const BLINKS := Vector2(1.5, 5.0)

## px it sees him from
@export var reach := 460.0

var _gaze := Gaze.new(SIDES, 5)
var _blink := 2.0

@onready var _player: Player = GameManager.get_player()


func _process(delta: float) -> void:
	var way := _player.global_position - global_position
	var near := way.length() < reach
	_gaze.follow(clampf(way.x / TURNS, -1.0, 1.0) if near else INF, delta)
	_blink -= delta
	if _blink < -BLINK:
		_blink = randf_range(BLINKS.x, BLINKS.y)
	if near and -way.y > absf(way.x) * STEEP:
		frame = UP
	else:
		frame = LIDS if _blink < 0.0 and _gaze.picture == 0 else _gaze.picture
