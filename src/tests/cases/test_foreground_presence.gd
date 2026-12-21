extends TrialsTest

const STEP := 4.0
const MAX_ALPHA_STEP := 0.35
const PLAYER := preload("res://nodes/player/player.tscn")


func test_foreground_never_pops_or_floats_in_any_catalog_level() -> void:
	var viewport := get_tree().root
	for info in LevelCatalog.levels:
		var level := (load(info.path) as PackedScene).instantiate() as Node2D
		DepthSpawner.spawn(level)
		var depth := level.get_node_or_null(NodePath(DepthSpawner.DEPTH_NODE)) as DepthDressing
		if depth == null:
			level.free()
			continue
		depth.quality_override = DepthQuality.FULL
		viewport.add_child(level)
		await depth.dressed
		var title := info.path.get_file().get_basename()
		_check_grown_from_surfaces(title, depth)
		_check_sweep(title, depth)
		viewport.canvas_transform = Transform2D.IDENTITY
		level.queue_free()
		await physics_frames(2)


func test_a_dressed_layer_fades_in() -> void:
	var level := (load(LevelCatalog.levels[0].path) as PackedScene).instantiate() as Node2D
	DepthSpawner.spawn(level)
	var depth := level.get_node(NodePath(DepthSpawner.DEPTH_NODE)) as DepthDressing
	depth.quality_override = DepthQuality.FULL
	get_tree().root.add_child(level)
	var layer := depth.find_children("*", "DepthLayer", true, false)[0] as DepthLayer
	while not layer.visible:
		await get_tree().process_frame
	check(layer.modulate.a < 0.5, "a finished layer starts see-through (%.2f)" % layer.modulate.a)
	await get_tree().create_timer(DepthDressing.REVEAL_TIME + 0.1).timeout
	check_near(layer.modulate.a, 1.0, 0.01, "and is fully there a moment later")
	level.queue_free()
	await physics_frames(2)


func test_a_piece_comes_back_slower_than_it_clears() -> void:
	var piece := preload("res://levels/depth/foreground/cave_rock_lip.tscn").instantiate() as ForegroundFade
	get_tree().root.add_child(piece)
	get_tree().root.canvas_transform = Transform2D(0.0, Vector2(248.0, 200.0))
	piece.modulate.a = piece.faded_alpha
	piece._process(0.1)
	check(piece.modulate.a < 0.5, "a piece in view eases back in (%.2f)" % piece.modulate.a)
	get_tree().root.canvas_transform = Transform2D(0.0, Vector2(248.0, 420.0))
	piece.modulate.a = piece.faded_alpha
	piece._process(0.1)
	check_near(piece.modulate.a, 1.0, 0.001, "a piece just out of view is already back")
	get_tree().root.canvas_transform = Transform2D.IDENTITY
	piece.free()


# props on ground or under a ceiling sit on the edge between a solid and a free cell
func _check_grown_from_surfaces(level: String, depth: DepthDressing) -> void:
	var foreground := depth.get_node_or_null(NodePath(DepthSpawner.FOREGROUND_NODE))
	if foreground == null:
		return
	var grid := depth.context.grid
	var floating: Array[String] = []
	for layer: PropLayer in foreground.find_children("*", "PropLayer", true, false):
		for prop: Node2D in layer.get_children():
			var above := grid.is_solid(grid.cell_at(prop.global_position + Vector2.UP))
			var below := grid.is_solid(grid.cell_at(prop.global_position + Vector2.DOWN))
			if above == below:
				floating.append(str(prop.global_position))
	check(floating.is_empty(), "%s: every foreground prop grows from a surface, floating at %s" % [level, floating])


func _check_sweep(level: String, depth: DepthDressing) -> void:
	var layers := depth.find_children("*", "ViewEdgeLayer", true, false)
	if layers.is_empty():
		return
	var viewport := get_tree().root
	var view := viewport.get_visible_rect()
	var zoom := _game_zoom()
	var used := depth.context.grid.cells()
	var world := Rect2(Vector2(used.position * SolidGrid.TILE), Vector2(used.size * SolidGrid.TILE))
	var paths: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(world.position.x, world.get_center().y), Vector2(world.end.x, world.get_center().y)]),
		PackedVector2Array([Vector2(world.get_center().x, world.position.y), Vector2(world.get_center().x, world.end.y)]),
		PackedVector2Array([world.position, world.end]),
	]
	var popped := ""
	var floated := ""
	for path in paths:
		var last := {}
		var steps := ceili(path[0].distance_to(path[1]) / STEP)
		for s in steps + 1:
			var at := path[0].lerp(path[1], float(s) / steps)
			viewport.canvas_transform = Transform2D(0.0, zoom, 0.0, view.size * 0.5 - at * zoom)
			for layer: ViewEdgeLayer in layers:
				layer._follow_view()
				layer._process(0.0)
				for holder: Node2D in layer.get_children():
					var alpha := holder.modulate.a if holder.visible else 0.0
					var drawn := _drawn_rect(holder)
					var shown := alpha > 0.01 and drawn.intersects(view)
					var before: Array = last.get(holder, [])
					last[holder] = [alpha, drawn, shown]
					if popped == "" and not before.is_empty() and (shown or before[2]):
						var jump: float = (drawn.position - (before[1] as Rect2).position).length()
						if absf(alpha - before[0]) > MAX_ALPHA_STEP or jump > STEP * layer.depth_scale * 2.0:
							popped = "%s at %s" % [layer.name, at]
					if floated == "" and layer.period_y > 0.0 and alpha > 0.99 and drawn.intersects(view) and drawn.position.y > view.position.y + 4.0:
						floated = "%s at %s" % [layer.name, at]
	check(popped == "", "%s: no edge piece pops in or out inside the view (%s)" % [level, popped])
	check(floated == "", "%s: a fully shown hanging piece starts beyond the top of the view (%s)" % [level, floated])


func _game_zoom() -> Vector2:
	var player := PLAYER.instantiate()
	var zoom := (player.get_node("Camera2D") as Camera2D).zoom
	player.free()
	return zoom


func _drawn_rect(holder: Node2D) -> Rect2:
	var drawn := Rect2()
	for sprite: Sprite2D in holder.find_children("*", "Sprite2D", true, false):
		var rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
		drawn = rect if not drawn.has_area() else drawn.merge(rect)
	return drawn
