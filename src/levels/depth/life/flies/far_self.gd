class_name FarSelf
extends Node2D
## Down there on the lit stage a wooden one, no bigger than a thumb, does what he did a moment ago.

const STRING := Color(0.9, 0.78, 0.55, 0.55)
const WOOD := Color(0.98, 0.86, 0.62)
const EDGE := Color(0.10, 0.06, 0.05)
const SHADOW := Color(0.18, 0.10, 0.06, 0.7)
const SHAFT := 640.0
const HIGH := 128.0

## s it is behind him
@export var late := 1.0
## px of the stage he can walk, from its middle
@export var half_stage := 74.0
@export var size := 1.0

var _ways := PackedVector2Array()
var _next := 0
var _filled := 0
var _floor := INF
var _player: Player


func _ready() -> void:
	_player = GameManager.get_player()
	_ways.resize(maxi(roundi(late * Engine.physics_ticks_per_second), 1))


func _physics_process(_delta: float) -> void:
	if _player.is_on_floor():
		_floor = _player.global_position.y
	_ways[_next] = Vector2(_player.global_position.x, minf(_player.global_position.y - _floor, 0.0))
	_next = (_next + 1) % _ways.size()
	_filled = mini(_filled + 1, _ways.size())
	queue_redraw()


func _draw() -> void:
	if _filled < _ways.size():
		return
	var now := _ways[_next]
	var before := _ways[(_next + 1) % _ways.size()]
	var x := roundf(clampf((now.x - 416.0) / SHAFT * 2.0, -1.0, 1.0) * half_stage)
	var up := roundf(maxf(now.y * 0.16, -58.0))
	var runs := absf(before.x - now.x) > 0.8
	var step := (int(now.x / 14.0) % 2) if runs else 0
	draw_rect(Rect2(x - 3.0, 0.0, 6.0, 1.0), SHADOW)
	var at := Vector2(x, up)
	for side: float in [-3.0, 0.0, 3.0]:
		var top := Vector2(x + side * 1.6, minf(up - 60.0, -HIGH))
		var foot := at + Vector2(side * 0.7, -9.0)
		draw_polyline_colors([foot, foot.lerp(top, 0.45), top], [STRING, STRING, Color(STRING, 0.0)], 1.0)
	draw_rect(Rect2(at + Vector2(-3.0, -10.0), Vector2(6.0, 10.0)), EDGE)
	draw_rect(Rect2(at + Vector2(-2.0, -9.0), Vector2(4.0, 4.0)), WOOD)
	draw_rect(Rect2(at + Vector2(-1.0, -5.0), Vector2(2.0, 3.0)), WOOD)
	draw_rect(Rect2(at + Vector2(-2.0 + step, -2.0), Vector2(1.0, 2.0 - step)), WOOD)
	draw_rect(Rect2(at + Vector2(1.0, -2.0), Vector2(1.0, 1.0 + step if runs else 2.0)), WOOD)
