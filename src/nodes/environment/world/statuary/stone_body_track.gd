class_name StoneBodyTrack
extends ReplayTrack
## A ghost's stone shows where it hung and fell, in one pose for all.

const LEAP := Vector2(200.0, -120.0)


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var body := target() as StoneBody
	var copy := GhostVisualCopy.Result.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	var figure := RigSnapshot.new()
	figure.top_level = false
	figure.z_as_relative = true
	figure.position = body.get_node(^"Skin").position
	copy.root.add_child(figure)
	figure.set_pose(StoneSkin.pose_of(body, body.leap if body.there else LEAP, body.facing))
	return copy
