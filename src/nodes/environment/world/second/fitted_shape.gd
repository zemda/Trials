class_name FittedShape
extends CollisionShape2D

@export var inset := 0.0
## the point of the box that lies on the piece's origin, 0 to 1
@export var hangs_by := Vector2(0.5, 0.5)


func fit(extent: Vector2) -> void:
	if shape == null:
		shape = RectangleShape2D.new()
	(shape as RectangleShape2D).size = (extent - Vector2.ONE * 2.0 * inset).maxf(0.0)
	position = extent * (Vector2(0.5, 0.5) - hangs_by)
