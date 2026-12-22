class_name RoomReplayTrack
extends ReplayTrack


func make_pose() -> ReplayPose:
	return RoomReplayPose.new(target() as RoomClock)
