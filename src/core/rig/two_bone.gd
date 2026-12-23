class_name TwoBone
extends RefCounted


static func bow(root: Vector2, tip: Vector2, length: float, sway: float) -> Vector2:
	var half := (tip - root) * 0.5
	var depth := sqrt(maxf(length * length * 0.25 - half.length_squared(), 0.0))
	return root + half + half.normalized().orthogonal() * depth * sway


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


static func joint_in_space(root: Vector3, tip: Vector3, upper: float, lower: float, bend: Vector3) -> Vector3:
	var span := tip - root
	if span.length_squared() < 0.0001:
		return root + bend.normalized() * upper
	var distance := clampf(span.length(), absf(upper - lower) + 0.5, upper + lower)
	var along := span.normalized()
	var back := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
	return root + along * back + bend.slide(along).normalized() * sqrt(maxf(upper * upper - back * back, 0.0))
