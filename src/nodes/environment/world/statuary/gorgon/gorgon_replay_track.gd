class_name GorgonReplayTrack
extends ReplayTrack


func shows_floor() -> bool:
	return false


func make_pose() -> ReplayPose:
	return GorgonReplayPose.new(target() as Gorgon)


func is_near_parent() -> bool:
	return false


func is_near(point: Vector2, slack: float) -> bool:
	var gorgon := target() as Gorgon
	return gorgon.awake.grow(slack).has_point(gorgon.to_local(point))


func read_visible() -> bool:
	return not (target() as Gorgon).is_beaten
