extends ReplayTrack


class DoorCopy:
	extends GhostVisualCopy.Result
	var art: Sprite2D
	var size: Vector2
	var way: int

	func place(pos: Vector2, _rot: float, _flip: bool) -> void:
		root.visible = pos.x > 0.0
		art.position = Vector2(way * (size.x * 0.5 - pos.x) - (pos.x if way < 0 else 0.0), -size.y)
		art.region_rect = Rect2(0.0, 0.0, pos.x, size.y)


func read_pos() -> Vector2:
	return Vector2((target() as PushDoor).left_px(), 0.0)


func ghost_hidden(pos: Vector2, _rot: float) -> bool:
	return read_visible() and absf(pos.x - read_pos().x) <= BarrierReplayTrack.HIDE_PX


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var door := target() as PushDoor
	var copy := DoorCopy.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	copy.root.global_position = door.global_position
	copy.size = door.size
	copy.way = door.way
	copy.art = (door.get_node("Art") as Sprite2D).duplicate()
	copy.art.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	copy.root.add_child(copy.art)
	return copy
