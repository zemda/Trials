class_name WorldPixels
extends Sprite2D
## Paints what of its parent's is in the group once for each px of the world and not for each of the screen, and shows that picture where it stands itself.

const GROUP := &"world_pixels"
## nobody else paints it
const LAYER := 1 << 8

## from its parent, further off it does not paint
@export var reach := Rect2(-800.0, -700.0, 1000.0, 740.0)

var _first: CanvasItem

@onready var _whole: Node2D = get_parent()
@onready var _view: SubViewport = $View


func _enter_tree() -> void:
	get_viewport().canvas_cull_mask &= ~LAYER
	RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _ready() -> void:
	_view.world_2d = get_world_2d()
	_view.canvas_cull_mask = LAYER
	texture = _view.get_texture()
	for part: CanvasItem in _whole.find_children("*", "CanvasItem", true, false):
		if part.is_in_group(GROUP):
			_take(part)


func _take(part: CanvasItem) -> void:
	if _first == null:
		_first = part
	part.visibility_layer = LAYER
	for piece: CanvasItem in part.find_children("*", "CanvasItem", true, false):
		piece.visibility_layer = LAYER
	var above := part.get_parent() as CanvasItem
	while above != null:
		above.visibility_layer |= LAYER
		above = above.get_parent() as CanvasItem


func _follow_view() -> void:
	var seen := DepthPlane.view_rect(get_viewport())
	visible = _first.visible and seen.intersects(Rect2(_whole.global_position + reach.position, reach.size))
	if not visible:
		return
	var corner := seen.position.floor()
	_view.size = _view.size.max(Vector2i(seen.size.ceil()) + Vector2i.ONE)
	_view.canvas_transform = Transform2D(0.0, -corner)
	global_position = corner
