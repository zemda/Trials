class_name PhaseBlockReplayTrack
extends ReplayTrack


func read_visible() -> bool:
	return (target() as PhaseBlock).is_solid()


func ghost_hidden(_pos: Vector2, _rot: float) -> bool:
	return read_visible()


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var block := target() as PhaseBlock
	var res := GhostVisualCopy.Result.new()
	res.root = GhostVisualCopy.new_root(copy_name)
	res.base_scale_x = 0.0
	var size := Vector2(block.cells) * PhaseBlock.TILE
	var art := NinePatchRect.new()
	art.position = -size / 2.0
	art.size = size
	art.patch_margin_left = PhaseBlock.PATCH
	art.patch_margin_right = PhaseBlock.PATCH
	art.patch_margin_top = PhaseBlock.PATCH
	art.patch_margin_bottom = PhaseBlock.PATCH
	art.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	art.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var variant: String = PhaseBlock.GROUP_KEYS[block.group]
	if block.group == 1 and block.cells.y > block.cells.x:
		variant += "_v"
	art.texture = load(PhaseBlock.ART % ["solid", variant])
	res.root.add_child(art)
	res.root.scale = block.global_transform.get_scale()
	return res
