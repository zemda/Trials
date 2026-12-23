@tool
class_name WovenDeck
extends StaticBody2D
## A step in the picture, open from below. White thread on the bare warp shows it before it is woven. Its place is its upper left end.

@export_range(1.0, 40.0) var tiles := 7.0:
	set(value):
		tiles = value
		_fit()
## a scrap of an old cloth, frayed and hung in the warp
@export var is_old := false:
	set(value):
		is_old = value
		_fit()
## px of the threads an old one hangs from
@export var hangs := 44.0:
	set(value):
		hangs = value
		queue_redraw()
@export var thread := Color(0.92, 0.9, 0.84)

@onready var _edge: NinePatchRect = $Edge
@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	_fit()


func _fit() -> void:
	if not is_node_ready():
		return
	var box := RectangleShape2D.new()
	box.size = Vector2(tiles * 16.0, 4.0)
	_shape.shape = box
	_shape.position = Vector2(tiles * 8.0, 2.0)
	_edge.size = box.size / _edge.scale
	_edge.visible = not is_old
	queue_redraw()


func _draw() -> void:
	if not is_old:
		return
	var wide := tiles * 16.0
	draw_rect(Rect2(0.0, 0.0, wide, 3.0), thread)
	draw_rect(Rect2(2.0, 3.0, wide - 4.0, 7.0), Color(0.3, 0.27, 0.32))
	for i in int(wide / 6.0):
		draw_line(Vector2(4.0 + i * 6.0, 10.0), Vector2(3.0 + i * 6.0, 15.0 + 9.0 * absf(sin(i * 2.3))), Color(0.42, 0.38, 0.43), 1.0)
	for x: float in [0.0, wide]:
		draw_line(Vector2(x, 0.0), Vector2(x, -hangs), Color(0.6, 0.56, 0.56), 1.0)
