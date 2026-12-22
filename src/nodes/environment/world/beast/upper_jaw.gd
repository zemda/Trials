class_name UpperJaw
extends Area2D
## Teeth that hang from a canvas board, put it under one. Only their tips bite. In the take they stand up behind him.

const TILE := 16.0

## tiles
@export var length := 12
@export var teeth := 12.0
@export var tips := 2.5
@export var house: TurnedSet

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(length, tips) * TILE - Vector2(8.0, 4.0)
	_shape.shape = box
	_shape.position = Vector2(length / 2.0, -teeth + tips / 2.0) * TILE + Vector2(0.0, 2.0)
	house.went_back.connect(_show_side)
	_show_side()


func _show_side() -> void:
	monitorable = house.is_turned
	z_index = 1 if house.is_turned else -2
	modulate = Color.WHITE if house.is_turned else Color(0.4, 0.4, 0.4)


func _draw() -> void:
	draw_rect(Rect2(0.0, -(teeth - tips) * TILE, length * TILE, (teeth - tips) * TILE), Color(0.3, 0.2, 0.2))
	for i in length / 2:
		var left := i * 2.0 * TILE
		draw_colored_polygon(PackedVector2Array([Vector2(left, -(teeth - tips) * TILE), Vector2(left + TILE, -teeth * TILE), Vector2(left + 2.0 * TILE, -(teeth - tips) * TILE)]), Color(0.85, 0.8, 0.7))
