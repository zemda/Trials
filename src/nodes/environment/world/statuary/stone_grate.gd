class_name StoneGrate
extends StaticBody2D
## Bronze bars over an opening, moonlight falls through them. He comes up through them and stands on them, stone walks on them.
## Its place is the middle of its top.

const TILE := 16.0

@export_range(1, 32) var tiles := 4


func _enter_tree() -> void:
	add_to_group(StoneFigure.FLOORS)


func _ready() -> void:
	var wide := tiles * TILE
	var bars := RectangleShape2D.new()
	bars.size = Vector2(wide, 8.0)
	($Shape as CollisionShape2D).shape = bars
	var art: Sprite2D = $Art
	art.region_rect.size.x = wide
	art.offset.x = wide * -0.5
	($Left as Sprite2D).position.x = wide * -0.5
	($Right as Sprite2D).position.x = wide * 0.5
	var light: MoonShaft = $Light
	light.opening = wide
	light.lay()
