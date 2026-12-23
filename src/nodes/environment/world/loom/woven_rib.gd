@tool
class_name WovenRib
extends StaticBody2D
## A hard piece in the picture that hangs over the floor of a strip. Closed from below and from the sides, open at the top like a basket. Its place is its lower left end.

@export_range(1.0, 40.0) var tiles := 5.0:
	set(value):
		tiles = value
		_fit()
@export_range(1.0, 7.0) var height := 3.0:
	set(value):
		height = value
		_fit()

@onready var _edge: NinePatchRect = $Edge
@onready var _shapes: Array[CollisionShape2D] = [$Under, $Left, $Right]


func _ready() -> void:
	_fit()


func _fit() -> void:
	if not is_node_ready():
		return
	var half := Vector2(tiles, height) * 8.0
	var middle := Vector2(half.x, -half.y)
	_edge.position = Vector2(0.0, -half.y * 2.0)
	_edge.size = half * 2.0 / _edge.scale
	for i in 3:
		var box := RectangleShape2D.new()
		box.size = Vector2((half.y if i > 0 else half.x) * 2.0 - 2.0, 4.0)
		_shapes[i].shape = box
	_shapes[0].position = middle + Vector2(0.0, half.y - 2.0)
	_shapes[1].position = middle - Vector2(half.x - 2.0, 0.0)
	_shapes[2].position = middle + Vector2(half.x - 2.0, 0.0)
