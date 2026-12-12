class_name NavStep
extends RefCounted

enum Type { WALK, JUMP, DROP }

var type: Type = Type.WALK
var from_cell := Vector2i.ZERO
var to_cell := Vector2i.ZERO
var cells: Array[Vector2i] = []
var target := Vector2.ZERO
var launch_position := Vector2.ZERO
var launch_velocity := Vector2.ZERO
var ledge_distance := 8.0
var ticks := 0
var duration := 0.0

var _arc := PackedVector2Array()


func is_flight() -> bool:
	return type != Type.WALK


func arc(profile: MovementProfile) -> PackedVector2Array:
	if type == Type.WALK or not _arc.is_empty():
		return _arc
	var flight := JumpTrajectory.simulate(profile, launch_velocity, ledge_distance, ticks,
			target.y - launch_position.y)
	for offset in flight.positions:
		_arc.append(launch_position + offset)
	return _arc
