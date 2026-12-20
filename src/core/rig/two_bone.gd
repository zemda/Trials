class_name TwoBone
extends RefCounted
## Two-bone inverse kinematics: where the middle joint of a limb goes when its ends are given.


## The joint between root and tip, bent towards the side of the line that faces bend. A limb pulled straight stays straight
## and one folded up keeps a little room.
static func joint(root: Vector2, tip: Vector2, upper: float, lower: float, bend: Vector2) -> Vector2:
	var span := tip - root
	var distance := clampf(span.length(), absf(upper - lower) + 0.5, upper + lower)
	if span.length_squared() < 0.0001:
		return root + bend.normalized() * upper
	var along := span.normalized()
	var back := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
	var side := Vector2(-along.y, along.x)
	if side.dot(bend) < 0.0:
		side = -side
	return root + along * back + side * sqrt(maxf(upper * upper - back * back, 0.0))
