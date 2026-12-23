class_name HandReplayTrack
extends ReplayTrack
## The place of a hand and how far it is shut.


class HandCopy:
	extends GhostVisualCopy.Result
	var fingers: Sprite2D

	func place(pos: Vector2, rot: float, _flip: bool) -> void:
		root.visible = true
		root.global_position = pos
		fingers.frame = floori(clampf(rot, 0.0, 1.0) * (fingers.hframes * fingers.vframes - 1) + 0.01)


@export var hand: GiantHand


func shows_floor() -> bool:
	return false


func read_pos() -> Vector2:
	return hand.arm.hand_place()


func read_rot() -> float:
	return hand.shut


func read_flip() -> bool:
	return false


func is_near(point: Vector2, slack: float) -> bool:
	return hand.place_now() != null and super(point, slack)


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var copy := HandCopy.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	copy.root.transform = Transform2D(0.0, hand.global_transform.get_origin())
	copy.root.z_index = -3
	var side := Node2D.new()
	side.scale.x = signf(hand.global_transform.determinant())
	copy.root.add_child(side)
	var palm := hand.fingers.get_parent() as Sprite2D
	for part: Sprite2D in [palm, hand.fingers]:
		var shown := Sprite2D.new()
		shown.texture = part.texture
		shown.material = part.material
		shown.centered = false
		shown.offset = part.offset
		shown.hframes = part.hframes
		shown.vframes = part.vframes
		side.add_child(shown)
		copy.fingers = shown
	return copy
