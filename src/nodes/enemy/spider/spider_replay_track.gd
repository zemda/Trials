class_name SpiderReplayTrack
extends ReplayTrack


func make_pose() -> ReplayPose:
	return SpiderReplayPose.new(target() as Spider)
