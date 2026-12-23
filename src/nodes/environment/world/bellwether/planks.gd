@tool
class_name Planks
extends StaticBody2D
## a plank floor he jumps up through

const BOARDS: Texture2D = preload("res://assets/sprites/world/bellwether/inside/floor.svg")
const BEAMS: Texture2D = preload("res://assets/sprites/world/bellwether/inside/ceiling.svg")
const THIN := 8.0

## px from its left end, the floor on top
@export var size := Vector2(64.0, 8.0):
	set(value):
		size = value
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_node_ready():
		return
	var box := RectangleShape2D.new()
	box.size = size
	var shape := get_child(0) as CollisionShape2D
	shape.shape = box
	shape.position = size * 0.5
	queue_redraw()


func _draw() -> void:
	if size.y > THIN:
		_draw_strip(BEAMS, size.y - THIN)
	_draw_strip(BOARDS, 0.0)


func _draw_strip(art: Texture2D, y: float) -> void:
	var long := float(art.get_width())
	var x := 0.0
	while x < size.x:
		var part := minf(size.x - x, long)
		draw_texture_rect_region(art, Rect2(x, y, part, art.get_height()), Rect2(0.0, 0.0, part, art.get_height()))
		x += part
