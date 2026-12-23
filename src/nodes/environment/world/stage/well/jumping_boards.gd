class_name JumpingBoards
extends Node2D
## The boards of the deck jump where the hand strikes, those in the middle highest, and fall back into their places.

## px
const BOARD := Vector2(8.0, 6.0)
## the hole one leaves
const HOLE := Color("#0b0c0c")
const PULL := 1100.0
const KICK := 210.0
## degrees one turns at most
const TURNS := 14.0
const LASTS := 0.6

@export var hand: BoneHand
@export var art: Texture2D
## px to each side
@export var reach := 80.0
@export_flags_2d_physics var floor_mask := 1

var _time := 0.0
var _boards := PackedFloat32Array()


func _ready() -> void:
	hand.struck.connect(_on_struck)
	_rest()


func _on_struck(at: Vector2) -> void:
	global_position = at.snapped(Vector2(BOARD.x, 1.0))
	reset_physics_interpolation()
	_find_boards()
	_time = 0.0
	visible = true
	set_physics_process(true)


# there are none beside the end of the deck
func _find_boards() -> void:
	_boards.clear()
	var space := get_world_2d().direct_space_state
	var under := PhysicsPointQueryParameters2D.new()
	under.collision_mask = floor_mask
	var count := int(reach / BOARD.x)
	for i in range(-count, count):
		var x := (i + 0.5) * BOARD.x
		under.position = global_position + Vector2(x, BOARD.y)
		if not space.intersect_point(under, 1).is_empty():
			_boards.append(x)


func _rest() -> void:
	visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time > LASTS:
		_rest()


func _draw() -> void:
	for x in _boards:
		var i := floori(x / BOARD.x)
		var away := absf(x) / reach
		var own := absf(sin(i * 12.9898))
		var since := _time - away * 0.06
		var high := (KICK * (1.0 - 0.65 * away) * (0.55 + 0.45 * own) - PULL * 0.5 * since) * since
		if since < 0.0 or high <= 0.0:
			continue
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(x - BOARD.x * 0.5, 0.0, BOARD.x, BOARD.y), HOLE)
		draw_set_transform(Vector2(x, -high), deg_to_rad(TURNS) * (own * 2.0 - 1.0) * minf(high / 8.0, 1.0))
		draw_texture_rect_region(art, Rect2(BOARD * -0.5 + Vector2(0.0, BOARD.y * 0.5), BOARD), Rect2(Vector2(posmod(i, 4) * BOARD.x, 0.0), BOARD))
