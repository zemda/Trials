class_name HouseDeck
extends Node2D
## a small floor on a house, a chimney top, he jumps up through it and rides it

const STONE := Color(0.24, 0.27, 0.28)
const LINE := Color(0.72, 0.8, 0.8)
const THICK := 8.0

@export var house: WalkingHouse
## px: x of its middle from the house's, height over the ridge
@export var spot := Vector2(0.0, 48.0)
@export var width := 48.0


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
	if visible:
		HouseRows.show_at(self, house.on_picture(Vector2.ZERO))


func _draw() -> void:
	var left := spot.x - width * 0.5
	draw_rect(Rect2(left + 8.0, -spot.y + THICK, width - 16.0, spot.y - THICK), STONE)
	draw_rect(Rect2(left, -spot.y, width, THICK), STONE)
	draw_rect(Rect2(left, -spot.y, width, 2.0), LINE)
