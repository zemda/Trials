class_name HungLamp
extends Node2D
## A lamp on a chain that swings to whatever side is down.

const GRAVITY := 980.0
const DRAG := 0.992
const PASSES := 6
const LINK := 8.0
## a chain that moves less than this in a tick hangs still, squared
const STILL := 0.0001
## from the rock to the ring the chain hangs in
const ARM := 22.0

@export var link: Texture2D
@export_range(2, 16) var links := 6

var _now := PackedVector2Array()
var _before := PackedVector2Array()
var _chain: Array[Sprite2D] = []

@onready var _lamp: Node2D = $Lamp


func _ready() -> void:
	for i in links:
		var piece := Sprite2D.new()
		piece.texture = link
		add_child(piece)
		move_child(piece, 0)
		_chain.append(piece)
	var ring := to_global(Vector2(0.0, ARM))
	for i in links + 1:
		_now.append(ring + Vector2(0.0, LINK * i))
	_before = _now.duplicate()
	_lay_out()


func _physics_process(delta: float) -> void:
	var drag := pow(DRAG, delta * 120.0)
	var moved := 0.0
	for i in range(1, _now.size()):
		var at := _now[i]
		moved = maxf(moved, at.distance_squared_to(_before[i]))
		_now[i] = at + (at - _before[i]) * drag + Vector2.DOWN * GRAVITY * delta * delta
		_before[i] = at
	for _pass in PASSES:
		for i in range(1, _now.size()):
			var span := _now[i] - _now[i - 1]
			var fix := span * (1.0 - LINK / maxf(span.length(), 0.001))
			if i == 1:
				_now[i] -= fix
			else:
				_now[i - 1] += fix * 0.5
				_now[i] -= fix * 0.5
	_lay_out()
	set_physics_process(moved > STILL)


func _lay_out() -> void:
	for i in _chain.size():
		_chain[i].global_position = (_now[i] + _now[i + 1]) * 0.5
		_chain[i].global_rotation = (_now[i + 1] - _now[i]).angle() - PI / 2.0
	_lamp.global_position = _now[-1]
	_lamp.global_rotation = (_now[-1] - _now[-2]).angle() - PI / 2.0


func _on_crossed(map: Transform2D) -> void:
	_now = map * _now
	_before = map * _before
	# a chain that stands on its head has to fall to some side
	_before[-1].x -= 0.5
	_lay_out()
	set_physics_process(true)
	propagate_call(&"reset_physics_interpolation")
