class_name HungFloor
extends Node
## a body that is drawn as a string between two ends, a recording keeps those and not its box

@export var cord: Line2D


static func of(body: Node) -> HungFloor:
	for child in body.get_children():
		if child is HungFloor:
			return child
	return null


func left() -> Vector2:
	return cord.to_global(cord.points[0])


func right() -> Vector2:
	return cord.to_global(cord.points[-1])
