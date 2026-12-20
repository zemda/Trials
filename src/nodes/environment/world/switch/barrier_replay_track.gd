class_name BarrierReplayTrack
extends ReplayTrack

const HIDE_PX: float = 2.0


class BarrierCopy:
	extends GhostVisualCopy.Result
	var body: Sprite2D
	var lip: Sprite2D
	var direction: int = 0
	var across: int = 16

	func place(pos: Vector2, _rot: float, _flip: bool, _flipping: bool) -> void:
		var px := pos.x
		if px <= 0.5:
			root.visible = false
			return
		var rect: Rect2
		match direction:
			SwitchBarrier.Dir.RIGHT:
				rect = Rect2(0, 0, px, across)
			SwitchBarrier.Dir.UP:
				rect = Rect2(0, 16.0 - px, across, px)
			SwitchBarrier.Dir.LEFT:
				rect = Rect2(16.0 - px, 0, px, across)
			_:
				rect = Rect2(0, 0, across, px)
		var phase := Vector2.ZERO
		if direction == SwitchBarrier.Dir.UP:
			phase.y = fposmod(-rect.size.y, 16.0)
		elif direction == SwitchBarrier.Dir.LEFT:
			phase.x = fposmod(-rect.size.x, 16.0)
		body.position = rect.position
		body.region_rect = Rect2(phase, rect.size)
		if lip != null:
			var lip_size := Vector2(rect.size.x, 2.0) if direction % 2 == 0 else Vector2(2.0, rect.size.y)
			var lip_pos := rect.position
			if direction == SwitchBarrier.Dir.DOWN:
				lip_pos = Vector2(0, rect.end.y - 2.0)
			elif direction == SwitchBarrier.Dir.RIGHT:
				lip_pos = Vector2(rect.end.x - 2.0, 0)
			lip.position = lip_pos
			lip.region_rect = Rect2(Vector2.ZERO, lip_size)
		root.visible = true


func read_pos() -> Vector2:
	return Vector2((target() as SwitchBarrier).length_px(), 0.0)


func ghost_hidden(pos: Vector2, _rot: float) -> bool:
	return read_visible() and absf(pos.x - read_pos().x) <= HIDE_PX


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var barrier := target() as SwitchBarrier
	var res := BarrierCopy.new()
	res.root = GhostVisualCopy.new_root(copy_name)
	res.base_scale_x = 0.0
	res.direction = barrier.direction
	res.across = barrier.across_px()
	res.root.global_position = barrier.global_position
	res.root.global_rotation = barrier.global_rotation
	res.root.scale = barrier.global_transform.get_scale()
	res.body = Sprite2D.new()
	res.body.centered = false
	res.body.region_enabled = true
	res.body.texture = SwitchBarrier.BRIDGE_TILE if barrier.extends_when_on else SwitchBarrier.GATE_TILE
	res.body.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	res.body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	res.body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	res.root.add_child(res.body)
	if not barrier.extends_when_on:
		res.lip = Sprite2D.new()
		res.lip.centered = false
		res.lip.region_enabled = true
		res.lip.texture = SwitchBarrier.LIP_H if barrier.direction % 2 == 0 else SwitchBarrier.LIP_V
		res.lip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		res.lip.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		res.root.add_child(res.lip)
	return res
