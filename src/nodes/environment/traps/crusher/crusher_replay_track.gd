class_name CrusherReplayTrack
extends ReplayTrack

@export var press: SpikePress


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var copy := super(copy_name)
	# it frees itself where there are no spikes
	if copy != null and is_instance_valid(press):
		copy.root.add_child(ReplayPush.new(press))
	return copy
