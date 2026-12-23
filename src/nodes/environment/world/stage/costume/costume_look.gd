class_name CostumeLook
extends Sprite2D
## What is seen of a costume, on its hook, on him and on the puppet that plays in it.

enum Place { HEAD, BACK }

@export var worn_on := Place.HEAD


func is_behind() -> bool:
	return worn_on == Place.BACK


## where it sits on the figure
func seat(pose: RigPose) -> Vector2:
	if worn_on == Place.BACK:
		return (pose.points[RigPose.SHOULDER_L] + pose.points[RigPose.SHOULDER_R]) / 2.0
	return pose.points[RigPose.HEAD] - LimpFigure.HALF_HEAD


## goes with what the one in it does, null hangs on the hook
func move(_wearer: MotionInput, _delta: float) -> void:
	pass
