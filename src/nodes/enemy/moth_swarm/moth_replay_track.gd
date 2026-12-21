class_name MothReplayTrack
extends ReplayTrack


func make_pose() -> ReplayPose:
	return MothReplayPose.new((target() as MothSwarm).cloud)
