class_name RigReplayTrack
extends ReplayTrack

@export var rig: NodePath


func make_pose() -> ReplayPose:
	return RigReplayPose.new(get_node(rig) as Node2D)
