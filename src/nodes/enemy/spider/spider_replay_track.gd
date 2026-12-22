class_name SpiderReplayTrack
extends CreatureReplayTrack


func make_pose() -> ReplayPose:
	return SpiderReplayPose.new(_view)


func read_pos() -> Vector2:
	return (target() as Spider).body.hub


func read_rot() -> float:
	return (target() as Spider).body.angle


func read_flip() -> bool:
	return (target() as Spider).direction < 0
