class_name HandDeck
extends StaticBody2D

const LAYER := 1 << 10

@onready var _shape: CollisionShape2D = $Shape
@onready var _edge: Line2D = $Edge


func _ready() -> void:
	carry(false)


func fit(length: float) -> void:
	var box: RectangleShape2D = _shape.shape
	box.size.x = length
	_edge.points = PackedVector2Array([Vector2(-length * 0.5, 1.0), Vector2(length * 0.5, 1.0)])


func lie(at: Vector2) -> void:
	position = at
	reset_physics_interpolation()
	carry(true)


func carry(on: bool) -> void:
	collision_layer = LAYER if on else 0
	_edge.visible = on


func shine(share: float) -> void:
	_edge.modulate.a = share
