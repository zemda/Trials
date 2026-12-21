class_name ShadeReplayTrack
extends ReplayTrack

## the rig group lives in world space, so the copy root stays at the origin


func make_pose() -> ReplayPose:
	var group := (target() as Shade).view().group()
	if group == null:
		return null
	return RigReplayPose.new(group)


func read_pos() -> Vector2:
	return Vector2.ZERO


func read_visible() -> bool:
	var group := (target() as Shade).view().group()
	return group != null and group.visible


func ghost_hidden(_pos: Vector2, _rot: float) -> bool:
	return false
