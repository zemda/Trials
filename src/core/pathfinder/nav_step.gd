class_name NavStep
extends RefCounted
## One step of a NavRoute. Positions are global positions of the body's origin.

enum Type { WALK, JUMP, DROP }

var type: Type = Type.WALK
var from_cell := Vector2i.ZERO
var to_cell := Vector2i.ZERO
## WALK: every cell walked through, from_cell first, to_cell last.
var cells: Array[Vector2i] = []
## Where the step ends: the standing position on to_cell (JUMP/DROP: where it lands).
var target := Vector2.ZERO
## JUMP/DROP: standing position on from_cell the flight starts from.
var launch_position := Vector2.ZERO
## JUMP/DROP: velocity set at launch; the horizontal part is held until landing.
var launch_velocity := Vector2.ZERO
## JUMP/DROP: distance from the launch point to the ledge edge (for drops).
var ledge_distance := 8.0
## JUMP/DROP: physics ticks from launch to touchdown.
var ticks := 0
## Planned time of the step in seconds.
var duration := 0.0

var _arc := PackedVector2Array()


func is_flight() -> bool:
	return type != Type.WALK


## The planned flight as global positions, one per physics tick (empty for WALK).
func arc(profile: MovementProfile) -> PackedVector2Array:
	if type == Type.WALK or not _arc.is_empty():
		return _arc
	var flight := JumpTrajectory.simulate(profile, launch_velocity, ledge_distance, ticks,
			target.y - launch_position.y)
	for offset in flight.positions:
		_arc.append(launch_position + offset)
	return _arc
