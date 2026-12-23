class_name ShadowThrower
extends Node2D

static var on_stage: Array[ShadowThrower] = []

## they know the height of the floor, a dark stage has none
@export var footlights: Footlights

var source: Callable


func _enter_tree() -> void:
	on_stage.append(self)


func _exit_tree() -> void:
	on_stage.erase(self)


func pose() -> RigPose:
	return source.call() if footlights != null and source.is_valid() else null


func floor_height() -> float:
	var here := footlights.to_local(global_position)
	var nearest := footlights.lamps[0]
	for lamp in footlights.lamps:
		if absf(lamp.x - here.x) < absf(nearest.x - here.x):
			nearest = lamp
	return footlights.to_global(nearest).y
