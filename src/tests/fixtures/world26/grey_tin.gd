extends Area2D
## cut tin of a grey room, from its top left corner

const TILE := 16.0

## in tiles
@export var size := Vector2(4.0, 1.0)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group(&"hazards")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size * TILE - Vector2(8.0, 4.0)
	shape.shape = box
	shape.position = size * TILE / 2.0
	add_child(shape)


func _draw() -> void:
	for i in int(size.x * 2.0):
		var left := i * 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(left, 0.0), Vector2(left + 4.0, size.y * TILE), Vector2(left + 8.0, 0.0)]), Color(0.7, 0.75, 0.78))
