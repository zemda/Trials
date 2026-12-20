class_name GhostVisualCopy
extends RefCounted


class Result:
	extends RefCounted
	var root: Node2D
	var rot_target: Node2D
	var flip_sprite: Sprite2D
	var flip_anim: AnimatedSprite2D
	var base_scale_x: float = 1.0
	var barrier_body: Sprite2D
	var barrier_lip: Sprite2D


static func build(real: Node2D, track_name: String, rot_src: Node = null) -> Result:
	var res := Result.new()
	var copy := new_root(track_name)
	res.root = copy
	if real is SwitchBarrier:
		_build_barrier(real as SwitchBarrier, res)
		return res
	if real is PhaseBlock:
		_build_phase_block(real as PhaseBlock, res)
		return res
	var world_scale := real.global_transform.get_scale()
	copy.scale = world_scale
	res.base_scale_x = absf(world_scale.x)
	var flip_src := _find_flip_source(real)
	_clone_tree(real, true, Transform2D.IDENTITY, flip_src, rot_src, res)
	if copy.get_child_count() == 0:
		copy.free()
		return null
	return res


static func new_root(track_name: String) -> Node2D:
	var root := Node2D.new()
	root.name = track_name
	root.modulate = GhostPlayback.TINT
	root.visible = false
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return root


static func _build_barrier(barrier: SwitchBarrier, res: Result) -> void:
	res.root.global_position = barrier.global_position
	res.root.global_rotation = barrier.global_rotation
	res.root.scale = barrier.global_transform.get_scale()
	var body := Sprite2D.new()
	body.centered = false
	body.region_enabled = true
	body.texture = SwitchBarrier.BRIDGE_TILE if barrier.extends_when_on else SwitchBarrier.GATE_TILE
	body.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	res.root.add_child(body)
	res.barrier_body = body
	if not barrier.extends_when_on:
		var lip := Sprite2D.new()
		lip.centered = false
		lip.region_enabled = true
		lip.texture = SwitchBarrier.LIP_H if barrier.direction % 2 == 0 else SwitchBarrier.LIP_V
		lip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		lip.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		res.root.add_child(lip)
		res.barrier_lip = lip


static func _build_phase_block(block: PhaseBlock, res: Result) -> void:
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


static func _find_flip_source(node: Node2D) -> Node:
	if node is Sprite2D or node is AnimatedSprite2D:
		return node
	var sprite := node.get_node_or_null("Sprite2D")
	if sprite is Sprite2D or sprite is AnimatedSprite2D:
		return sprite
	return null


static func _clone_tree(
	node: Node,
	is_root: bool,
	parent_xform: Transform2D,
	flip_src: Node,
	rot_src: Node,
	res: Result,
) -> void:
	if not is_root:
		if node is AimLockReticle:
			return
		if node is CanvasItem and not (node as CanvasItem).visible:
			return
	var xform := Transform2D.IDENTITY if is_root else (parent_xform * (node as Node2D).transform if node is Node2D else parent_xform)
	var cloned := copy_node(node, xform, res.root)
	if cloned != null:
		if node == flip_src:
			if cloned is Sprite2D:
				res.flip_sprite = cloned as Sprite2D
			elif cloned is AnimatedSprite2D:
				res.flip_anim = cloned as AnimatedSprite2D
		if node == rot_src and cloned is Node2D:
			res.rot_target = cloned as Node2D
	if node is Control:
		return
	for child in node.get_children():
		_clone_tree(child, false, xform, flip_src, rot_src, res)


static func copy_node(src: Node, xform: Transform2D, copy_root: Node2D) -> CanvasItem:
	if src is Sprite2D:
		return _copy_sprite(src as Sprite2D, xform, copy_root)
	if src is AnimatedSprite2D:
		return _copy_animated_sprite(src as AnimatedSprite2D, xform, copy_root)
	if src is Line2D:
		return _copy_line(src as Line2D, xform, copy_root)
	if src is Polygon2D:
		return _copy_polygon(src as Polygon2D, xform, copy_root)
	if src is TileMapLayer:
		return _copy_tilemap(src as TileMapLayer, xform, copy_root)
	if src is NinePatchRect:
		return _copy_nine_patch(src as NinePatchRect, xform, copy_root)
	if src is TextureRect:
		return _copy_texture_rect(src as TextureRect, xform, copy_root)
	if src is ColorRect:
		return _copy_color_rect(src as ColorRect, xform, copy_root)
	return null


static func _copy_sprite(s: Sprite2D, xform: Transform2D, copy_root: Node2D) -> Sprite2D:
	var c := Sprite2D.new()
	c.texture = s.texture
	c.centered = s.centered
	c.offset = s.offset
	c.flip_h = s.flip_h
	c.flip_v = s.flip_v
	c.hframes = s.hframes
	c.vframes = s.vframes
	c.frame = s.frame
	c.region_enabled = s.region_enabled
	c.region_rect = s.region_rect
	c.region_filter_clip_enabled = s.region_filter_clip_enabled
	_finish_node2d(s, c, xform, copy_root)
	return c


static func _copy_animated_sprite(a: AnimatedSprite2D, xform: Transform2D, copy_root: Node2D) -> AnimatedSprite2D:
	var c := AnimatedSprite2D.new()
	c.sprite_frames = a.sprite_frames
	c.animation = a.animation
	c.frame = a.frame
	c.centered = a.centered
	c.offset = a.offset
	c.flip_h = a.flip_h
	c.flip_v = a.flip_v
	c.stop()
	_finish_node2d(a, c, xform, copy_root)
	return c


static func _copy_line(l: Line2D, xform: Transform2D, copy_root: Node2D) -> Line2D:
	if l.points.size() < 2:
		return null
	var c := Line2D.new()
	c.points = l.points
	c.width = l.width
	c.width_curve = l.width_curve
	c.default_color = l.default_color
	c.gradient = l.gradient
	c.texture = l.texture
	c.texture_mode = l.texture_mode
	c.joint_mode = l.joint_mode
	c.begin_cap_mode = l.begin_cap_mode
	c.end_cap_mode = l.end_cap_mode
	c.closed = l.closed
	c.antialiased = l.antialiased
	_finish_node2d(l, c, xform, copy_root)
	return c


static func _copy_polygon(p: Polygon2D, xform: Transform2D, copy_root: Node2D) -> Polygon2D:
	if p.polygon.size() < 3:
		return null
	var c := Polygon2D.new()
	c.polygon = p.polygon
	c.uv = p.uv
	c.color = p.color
	c.vertex_colors = p.vertex_colors
	c.texture = p.texture
	c.texture_offset = p.texture_offset
	c.texture_scale = p.texture_scale
	c.texture_rotation = p.texture_rotation
	c.invert_enabled = p.invert_enabled
	c.antialiased = p.antialiased
	_finish_node2d(p, c, xform, copy_root)
	return c


static func _copy_tilemap(tm: TileMapLayer, xform: Transform2D, copy_root: Node2D) -> TileMapLayer:
	var c := TileMapLayer.new()
	c.collision_enabled = false
	c.navigation_enabled = false
	c.use_kinematic_bodies = false
	c.tile_set = tm.tile_set
	c.tile_map_data = tm.tile_map_data
	_finish_node2d(tm, c, xform, copy_root)
	return c


static func _copy_nine_patch(np: NinePatchRect, xform: Transform2D, copy_root: Node2D) -> NinePatchRect:
	var c := NinePatchRect.new()
	c.texture = np.texture
	c.region_rect = np.region_rect
	c.patch_margin_left = np.patch_margin_left
	c.patch_margin_top = np.patch_margin_top
	c.patch_margin_right = np.patch_margin_right
	c.patch_margin_bottom = np.patch_margin_bottom
	c.axis_stretch_horizontal = np.axis_stretch_horizontal
	c.axis_stretch_vertical = np.axis_stretch_vertical
	c.draw_center = np.draw_center
	_finish_control(np, c, xform, copy_root)
	return c


static func _copy_texture_rect(tr: TextureRect, xform: Transform2D, copy_root: Node2D) -> TextureRect:
	var c := TextureRect.new()
	c.texture = tr.texture
	c.expand_mode = tr.expand_mode
	c.stretch_mode = tr.stretch_mode
	c.flip_h = tr.flip_h
	c.flip_v = tr.flip_v
	_finish_control(tr, c, xform, copy_root)
	return c


static func _copy_color_rect(cr: ColorRect, xform: Transform2D, copy_root: Node2D) -> ColorRect:
	var c := ColorRect.new()
	c.color = cr.color
	_finish_control(cr, c, xform, copy_root)
	return c


static func _finish_node2d(src: CanvasItem, dst: Node2D, xform: Transform2D, copy_root: Node2D) -> void:
	dst.transform = xform
	_copy_canvas_props(src, dst)
	copy_root.add_child(dst)


static func _finish_control(src: Control, dst: Control, xform: Transform2D, copy_root: Node2D) -> void:
	dst.position = src.position
	dst.size = src.size
	dst.rotation = src.rotation
	dst.scale = src.scale
	dst.pivot_offset = src.pivot_offset
	dst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_copy_canvas_props(src, dst)
	if xform == Transform2D.IDENTITY:
		copy_root.add_child(dst)
	else:
		var holder := Node2D.new()
		holder.transform = xform
		holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		holder.add_child(dst)
		copy_root.add_child(holder)


static func _copy_canvas_props(src: CanvasItem, dst: CanvasItem) -> void:
	dst.modulate = src.modulate
	dst.self_modulate = src.self_modulate
	dst.texture_filter = src.texture_filter
	dst.texture_repeat = src.texture_repeat
	dst.z_index = 0
	dst.z_as_relative = true
	dst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
