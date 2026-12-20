class_name RailSawReplayTrack
extends ReplayTrack


func read_rot() -> float:
	var sprite := rot_source() as Node2D
	return sprite.rotation if sprite != null else super.read_rot()


func rot_source() -> Node:
	return target().get_node_or_null("Sprite2D")
