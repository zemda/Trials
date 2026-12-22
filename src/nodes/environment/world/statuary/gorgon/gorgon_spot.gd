class_name GorgonSpot
extends Node2D
## A round spot where her look falls straight. Who throws it back from here hits what is named, a flag rises beside him.
## Its place is on the floor.

const DULL := Color(0.45, 0.4, 0.3, 0.5)
const GOLD := Color(1.0, 0.86, 0.45, 1.0)
const HIGH := 44.0
const FLAT := 0.16

## what turns to stone, nothing is her own face
@export var snakes: Array[GorgonSnake] = []
@export_range(8.0, 96.0, 1.0) var radius := 30.0
## lights up after the hit
@export var flag: Checkpoint

@export_storage var is_used := false

var _gleam := 0.0


func _ready() -> void:
	show_flag()


func holds(body: Rect2) -> bool:
	return absf(body.get_center().x - global_position.x) <= radius and absf(body.end.y - global_position.y) < HIGH


func box() -> Rect2:
	return Rect2(global_position - Vector2(radius, 0.0), Vector2(radius * 2.0, 0.0))


## the flag takes him as soon as it is there
func use(by: Player) -> void:
	is_used = true
	gleam(0.0)
	show_flag()
	if flag != null:
		flag.body_entered.emit(by)


func show_flag() -> void:
	if flag != null:
		flag.visible = is_used
		flag.set_deferred(&"monitoring", is_used)


func gleam(amount: float) -> void:
	if not is_equal_approx(amount, _gleam):
		_gleam = amount
		queue_redraw()


func _draw() -> void:
	if is_used:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLAT))
	draw_circle(Vector2.ZERO, radius, DULL.lerp(GOLD, _gleam))
	draw_circle(Vector2.ZERO, radius * 0.72, Color(0.1, 0.09, 0.08, 1.0).lerp(GOLD, _gleam * 0.55))
	draw_arc(Vector2.ZERO, radius * 0.4, 0.0, TAU, 24, DULL.lerp(GOLD, _gleam), 3.0)
