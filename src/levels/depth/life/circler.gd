class_name Circler
extends Node2D
## A long bony thing that swims past outside, always about as high as the view. The body follows the head bone by bone.

const LOST := 900.0
const CLIMB := 26.0

@export var head: Texture2D
## where the neck meets the head, in px of its art
@export var neck := Vector2(20.0, 32.0)
@export var color := Color(0.1, 0.08, 0.06)
@export var bones := 40
@export var spacing := 22.0
@export var rib_length := 96.0
@export var thickness := 30.0
@export var speed := 62.0
## it turns around this far beside the view
@export var turn_at := 900.0
## length and height of its waves
@export var wave := Vector2(210.0, 34.0)

var _spine := PackedVector2Array()
var _before := PackedVector2Array()
var _way := 1.0
var _run := 0.0
var _height := 0.0


func _ready() -> void:
	_spine.resize(bones)
	_before.resize(bones)
	restart()


func restart() -> void:
	var middle := (get_viewport() as VistaPlane).middle()
	_height = middle.y
	_run = -turn_at
	_way = 1.0
	for i in bones:
		_spine[i] = Vector2(middle.x + _run - i * spacing, _height)
		_before[i] = _spine[i]


func _physics_process(delta: float) -> void:
	var middle := (get_viewport() as VistaPlane).middle()
	if absf(middle.y - _height) > LOST:
		restart()
	for i in bones:
		_before[i] = _spine[i]
	_run += speed * _way * delta
	if _run * _way > turn_at:
		_way = -_way
	_height = move_toward(_height, middle.y, CLIMB * delta)
	var goal := Vector2(middle.x + _run, _height + sin(_run / wave.x * TAU) * wave.y)
	_spine[0] = _spine[0].move_toward(goal, speed * 1.6 * delta)
	for i in range(1, bones):
		_spine[i] = _spine[i - 1] + (_spine[i] - _spine[i - 1]).limit_length(spacing)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var fraction := Engine.get_physics_interpolation_fraction()
	var front := _before[0].lerp(_spine[0], fraction)
	var last := front
	for i in range(1, bones):
		var at := _before[i].lerp(_spine[i], fraction)
		var along := (last - at).normalized()
		var girth := sin(pow(i / float(bones), 0.6) * PI)
		draw_line(last, at, color, maxf(thickness * (0.35 + 0.65 * girth), 2.0))
		if i % 2 == 0:
			_draw_rib(at, along, along.orthogonal() * girth)
			_draw_rib(at, along, along.orthogonal() * -girth)
		last = at
	var ahead := _spine[0] - _spine[1]
	draw_set_transform(front, ahead.angle(), Vector2(1.0, -1.0 if ahead.x < 0.0 else 1.0))
	draw_texture(head, -neck)


func _draw_rib(at: Vector2, along: Vector2, out: Vector2) -> void:
	var bend := at + out * rib_length * 0.62
	draw_line(at, bend, color, 8.0)
	draw_line(bend, at + (out - along * 0.55 * out.length()) * rib_length, color, 5.0)
