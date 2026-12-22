@tool
class_name WovenHouse
extends AnimatableBody2D
## A house out of thread that walks over the cloth. Its roof carries, else one goes through it. Its place is its lower left end.

@export_range(2.0, 12.0) var tiles := 6.0:
	set(value):
		tiles = value
		queue_redraw()
@export_range(2.0, 7.0) var height := 3.5:
	set(value):
		height = value
		queue_redraw()
@export var thread := Color(0.92, 0.9, 0.84)
## px of a step
@export var step := 26.0

@onready var _shape: CollisionShape2D = $Roof
@onready var _legs: Array[Node2D] = [$Leg1, $Leg2, $Leg3, $Leg4]


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(tiles * 16.0, 4.0)
	_shape.shape = box
	_shape.position = Vector2(tiles * 8.0, 2.0 - height * 16.0)
	for i in 4:
		_legs[i].position = Vector2(tiles * 16.0 * (0.16 + 0.68 * i / 3.0), -14.0)


func walk_to(x: float) -> void:
	position.x = x
	for i in 4:
		_legs[i].rotation = 0.5 * sin(TAU * (x / (step * 2.0) + i * 0.5))


func _draw() -> void:
	var wide := tiles * 16.0
	var top := -height * 16.0
	draw_rect(Rect2(0.0, top, wide, 3.0), thread)
	draw_polyline(PackedVector2Array([Vector2(7.0, top), Vector2(5.0, -14.0), Vector2(wide - 5.0, -14.0), Vector2(wide - 7.0, top)]), thread, 2.0)
	draw_rect(Rect2(wide * 0.62, top + 12.0, 9.0, 11.0), thread, false, 2.0)
