class_name DepthDressing
extends Node2D

const GRID_MARGIN := 24
const FULL_ONLY := &"depth_full"

## How far back solid ground reaches, as the apparent size of its back face.
@export_range(0.7, 1.0, 0.01) var back_scale := 0.88
## Forces a quality instead of the player's setting, -1 follows the setting.
@export var quality_override := -1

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
	var watch := ForegroundWatch.new()
	watch.level = context.level
	add_child(watch)
	context.player = get_tree().get_first_node_in_group("Player") as Node2D
	var background := get_parent().get_node_or_null("Background") as DepthContext.Background
	if background != null:
		context.read_background(background)
	var layers := find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.has_method("build") and not node.is_queued_for_deletion())
	for layer: CanvasItem in layers:
		layer.hide()
	for layer: CanvasItem in layers:
		await layer.call("build", context)
		layer.show()
		await get_tree().process_frame
