class_name FallingStones
extends Node2D

const SAND := 0.5
const HALF := 9.0

@export var chapel: Chapel
## x of each, from here
@export var places := PackedFloat32Array([-48.0, 32.0, 112.0])
@export var falls := 112.0
@export var gravity := 900.0

var _next := 0
var _at := 0
var _since := INF

@onready var _stone: Area2D = $Stone


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(Chapel.LOOSE)
	reset()


func reset() -> void:
	_next = 0
	_since = INF
	_place(0.0)


func footfall() -> void:
	if chapel.count() > 0:
		return
	_at = _next
	_next = (_next + 1) % places.size()
	_since = 0.0


func _physics_process(delta: float) -> void:
	if _since == INF:
		return
	_since += delta
	var low := gravity * 0.5 * pow(maxf(_since - SAND, 0.0), 2.0)
	if low >= falls:
		_since = INF
	_place(low)


func _place(low: float) -> void:
	var is_loose := _since != INF
	_stone.visible = is_loose
	_stone.position = Vector2(places[_at], low)
	_stone.collision_layer = 4 if is_loose and low > 0.0 else 0
	queue_redraw()


func _draw() -> void:
	if _since < SAND + 0.2:
		for i in 6:
			var gone := fmod(_since * 2.4 + i * 0.17, 1.0)
			draw_rect(Rect2(places[_at] + sin(i * 5.0) * 4.0, falls * gone * gone, 1.5, 5.0), Color(0.8, 0.75, 0.6, 1.0 - gone * 0.6))
