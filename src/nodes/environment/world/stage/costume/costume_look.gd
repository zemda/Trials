class_name CostumeLook
extends Sprite2D

enum Place { HEAD, BACK }

@export var worn_on := Place.HEAD


func is_behind() -> bool:
	return worn_on == Place.BACK


func seat(pose: RigPose) -> Vector2:
	if worn_on == Place.BACK:
		return (pose.points[RigPose.SHOULDER_L] + pose.points[RigPose.SHOULDER_R]) / 2.0
	return pose.points[RigPose.HEAD] - LimpFigure.HALF_HEAD


func move(_wearer: MotionInput, _delta: float) -> void:
	pass
