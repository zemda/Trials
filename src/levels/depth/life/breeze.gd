class_name Breeze
extends RefCounted


static func at(x: float) -> float:
	var time := float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second
	var gust := 0.55 + 0.45 * sin(time * 0.31 - x * 0.004)
	return gust * (0.65 * sin(time * 1.1 - x * 0.012) + 0.35 * sin(time * 2.7 - x * 0.031))
