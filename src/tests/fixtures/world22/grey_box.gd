extends StaticBody2D
## a block of a grey room, from its top left corner

const TILE := 16.0

## in tiles
@export var size := Vector2(4.0, 1.0)


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size * TILE
	shape.shape = box
	shape.position = box.size / 2.0
	add_child(shape)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size * TILE), Color(0.22, 0.22, 0.25))
	draw_rect(Rect2(Vector2.ZERO, size * TILE), Color(0.55, 0.55, 0.58), false, 1.0)
