class_name HouseDeck
extends Node2D
## a small floor on a house, a chimney top, he jumps up through it and rides it

const STACK: Texture2D = preload("res://assets/sprites/world/bellwether/inside/chimney.svg")
const THICK := 8.0
# weed hangs beside the slab
const BESIDE := 4.0

@export var house: WalkingHouse
## px: x of its middle from the house's, height over the ridge
@export var spot := Vector2(0.0, 48.0)
@export var width := 48.0

var _carries := false


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)


func _ready() -> void:
	if house.is_node_ready():
		_build()
	else:
		house.ready.connect(_build)


func _build() -> void:
	house.add_floor(Rect2(spot.x - width * 0.5, -spot.y, width, THICK))


func _show() -> void:
	visible = house.is_seen()
	if not visible:
		return
	HouseRows.show_at(self, house.on_picture(Vector2.ZERO))
	if house.is_here() != _carries:
		_carries = not _carries
		queue_redraw()


# the stack stops over the ridge, the edge of the roof runs on under it
func _draw() -> void:
	var place := Rect2(spot.x - width * 0.5 - BESIDE, -spot.y, width + BESIDE * 2.0, spot.y - 1.0)
	draw_texture_rect_region(STACK, place, Rect2(0.0, 0.0, STACK.get_width(), place.size.y))
	if _carries:
		draw_rect(Rect2(spot.x - width * 0.5, -spot.y, width, 2.0), InsidePainter.EDGE)
