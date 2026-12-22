class_name DepthDressing
extends Node2D

signal dressed

const GRID_MARGIN := 24
const FULL_ONLY := &"depth_full"
const REVEAL_TIME := 0.5

## How far back solid ground reaches, as the apparent size of its back face.
@export_range(0.7, 1.0, 0.01) var back_scale := 0.88
## Forces a quality instead of the player's setting, -1 follows the setting.
@export var quality_override := -1
@export var light: PlaceLight

var context: DepthContext


## builds one layer per frame, a big level takes a hundred milliseconds of rules and masks
func _ready() -> void:
	var quality := GameOptions.depth_quality() if quality_override < 0 else quality_override
	var ground := get_parent().get_node_or_null("Map/base") as TileMapLayer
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
	context.grid = SolidGrid.from_layer(ground, GRID_MARGIN)
	context.back_scale = back_scale
	context.quality = quality
	context.light = light
	context.player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var background := get_parent().get_node_or_null("Background") as Background
	if background != null:
		context.read_background(background)
	var layers := find_children("*", "DepthLayer", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	for layer: DepthLayer in layers:
		layer.hide()
	if not context.level.is_node_ready():
		await context.level.ready
	context.watch = ForegroundWatch.new()
	context.watch.level = context.level
	add_child(context.watch)
	for layer: DepthLayer in layers:
		await layer.build(context)
		_reveal(layer)
		await get_tree().process_frame
	dressed.emit()


# the loading screen is gone while layers still build
func _reveal(layer: DepthLayer) -> void:
	var alpha := layer.modulate.a
	layer.modulate.a = 0.0
	layer.show()
	create_tween().tween_property(layer, "modulate:a", alpha, REVEAL_TIME)
