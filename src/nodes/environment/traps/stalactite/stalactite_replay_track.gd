class_name StalactiteReplayTrack
extends ReplayTrack


func read_visible() -> bool:
	var sprite := target().get_node_or_null("Sprite2D") as CanvasItem
	return sprite.visible if sprite != null else super.read_visible()
