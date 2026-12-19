class_name TwoBoneIK
extends RefCounted


static func solve(joint: Vector2, foot: Vector2, upper: float, lower: float, bend_forward: bool) -> Vector2:
	var to := foot - joint
	var reach_max := upper + lower - 0.01
	var distance := clampf(to.length(), absf(upper - lower) + 0.01, reach_max)
	var aim := atan2(-to.x, to.y)
	var cosine := (upper * upper + distance * distance - lower * lower) / (2.0 * upper * distance)
	var bend := acos(clampf(cosine, -1.0, 1.0))
	var thigh_angle := aim - bend if bend_forward else aim + bend
	var knee := joint + Vector2(-sin(thigh_angle), cos(thigh_angle)) * upper
	var below := foot - knee
	return Vector2(thigh_angle, atan2(-below.x, below.y) - thigh_angle)
