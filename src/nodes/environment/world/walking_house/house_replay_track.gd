class_name HouseReplayTrack
extends ReplayTrack
## A ghost's house is a line where its roof was, and one for each floor in it.

const THIN := 2.0


func read_visible() -> bool:
	return (target() as StaticBody2D).collision_layer != 0


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var copy := GhostVisualCopy.Result.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	for shape: CollisionShape2D in target().find_children("*", "CollisionShape2D", false, false):
		if not shape.one_way_collision:
			continue
		var box := shape.shape.get_rect()
		var line := Line2D.new()
		line.width = THIN
		line.position = shape.position + Vector2(0.0, box.position.y + THIN * 0.5)
		line.points = [Vector2(box.position.x, 0.0), Vector2(box.end.x, 0.0)]
		copy.root.add_child(line)
	return copy
