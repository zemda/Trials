class_name LiftReplayTrack
extends ReplayTrack
## A ghost's cloth is a line where its edge was.

const THIN := 2.0


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var box: CollisionShape2D = target().get_node("Box")
	var half := box.shape.get_rect().size.x * 0.5
	var line := Line2D.new()
	line.width = THIN
	line.points = [Vector2(-half, THIN * 0.5), Vector2(half, THIN * 0.5)]
	var copy := GhostVisualCopy.Result.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	copy.root.add_child(line)
	return copy
