class_name StoneGrate
extends StaticBody2D
## Bronze bars over an opening. He comes up through them and stands on them, stone walks on them. Its place is the middle of its top.

const TILE := 16.0

@export_range(1, 32) var tiles := 4


func _enter_tree() -> void:
	add_to_group(StoneFigure.FLOORS)


func _ready() -> void:
	var bars := RectangleShape2D.new()
	bars.size = Vector2(tiles * TILE, 8.0)
	($Shape as CollisionShape2D).shape = bars
	var art: Sprite2D = $Art
	art.region_rect.size.x = tiles * TILE
	art.offset.x = tiles * TILE * -0.5
