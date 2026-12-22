class_name ArmSwing
extends Resource
## degrees from hanging down, forward positive. the arm on the side he faces leads

@export var walk_lead := Vector2(-14.0, 34.0)
@export var walk_trail := Vector2(-38.0, 4.0)
@export var walk_length := 4.5
@export var run_lead := Vector2(-14.0, 42.0)
@export var run_trail := Vector2(-46.0, 6.0)
@export var run_length := 4.8


func hand(leads: bool, swing: float, pace: float) -> Vector2:
	var walk := walk_lead if leads else walk_trail
	var arc := walk.lerp(run_lead if leads else run_trail, pace)
	var angle := deg_to_rad(lerpf(arc.x, arc.y, (swing + 1.0) * 0.5))
	return Vector2(sin(angle), cos(angle)) * lerpf(walk_length, run_length, pace) * RigPose.CELL
