class_name DepthDressing
extends Node2D

signal dressed

const FULL_ONLY := &"depth_full"
const REVEAL_TIME := 0.5

## How far back solid ground reaches, as the apparent size of its back face.
@export_range(0.7, 1.0, 0.01) var back_scale := 0.88
## Forces a quality instead of the player's setting, -1 follows the setting.
@export var quality_override := -1
@export var light: PlaceLight
## cells round the ground
@export var grid_margin := 24

## with one the layers share its frames and show together at the end
var pacer: FramePacer
var context: DepthContext
## px of the view that near things leave free, as where a list stands
var calm := Rect2():
	set(value):
		calm = value
		if context != null and context.watch != null:
			context.watch.calm = value


## builds one layer per frame, a big level takes a hundred milliseconds of rules and masks
func _ready() -> void:
	var quality := GameOptions.depth_quality() if quality_override < 0 else quality_override
	var ground := get_parent().get_node_or_null("Map/base") as TileMapLayer
	if quality == DepthQuality.OFF:
		_leave_stills()
	if quality == DepthQuality.OFF or ground == null:
		queue_free()
		return
	if quality < DepthQuality.FULL:
		for node in get_tree().get_nodes_in_group(FULL_ONLY):
			if is_ancestor_of(node):
				node.queue_free()
	context = DepthContext.new()
	context.level = get_parent() as Node2D
	context.ground = ground
	context.grid = SolidGrid.from_layer(ground, grid_margin)
	context.back_scale = back_scale
	context.quality = quality
	context.pacer = pacer
	context.player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var background := get_parent().get_node_or_null("Background") as Background
	if background != null:
		context.read_background(background)
	var layers := find_children("*", "DepthLayer", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	for layer: DepthLayer in layers:
		layer.hide()
	if not context.level.is_node_ready():
		await context.level.ready
	await _breathe()
	context.watch = ForegroundWatch.new()
	context.watch.level = context.level
	context.watch.calm = calm
	add_child(context.watch)
	_let_light_in(layers)
	for layer: DepthLayer in layers:
		layer.prepare(context)
		await _breathe()
	for layer: DepthLayer in layers:
		await layer.build(context)
		await _breathe()
		if pacer == null:
			_reveal(layer)
			await get_tree().process_frame
	if pacer != null:
		for layer: DepthLayer in layers:
			layer.show()
	dressed.emit()


func _breathe() -> void:
	if pacer != null:
		await pacer.pace()


func _leave_stills() -> void:
	var background := get_parent().get_node_or_null("Background") as Background
	for vista: Vista in find_children("*", "Vista", true, false):
		var still := StillVista.of(vista, light if light != null else PlaceLight.new(), background)
		if still != null:
			get_parent().add_child.call_deferred(still)


## sheets of world behind the play plane cannot do without a light, everything else looks as drawn when there is none
func _let_light_in(layers: Array[Node]) -> void:
	context.light = light
	if light == null and layers.any(func(layer: Node) -> bool: return layer is Vista):
		context.light = PlaceLight.new()
	context.front_mask = context.grid.to_texture()
	context.windows.assign(find_children("*", "WallWindow", true, false))
	if context.light == null or context.quality < DepthQuality.FULL:
		return
	context.shapes = PlayShapes.new()
	context.shapes.setup(context, [self, context.ground, context.level.get_node_or_null("Background")])
	add_child(context.shapes)


## shows the same dressing through a mirror, for a hall that hangs upside down
func hang(picture: Transform2D) -> void:
	context.watch.hang(picture)
	if context.shapes != null:
		context.shapes.hang(picture)
	for plane: DepthPlane in find_children("*", "DepthPlane", true, false):
		plane.hang(picture)


# the loading screen is gone while layers still build
func _reveal(layer: DepthLayer) -> void:
	var alpha := layer.modulate.a
	layer.modulate.a = 0.0
	layer.show()
	create_tween().tween_property(layer, "modulate:a", alpha, REVEAL_TIME)
