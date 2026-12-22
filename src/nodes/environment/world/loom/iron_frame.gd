class_name IronFrame
extends AnimatableBody2D
## an iron frame that the clack moves between two places, one way floor, it takes no knots

const TILE := 16.0
const THICK := 8.0
const IRON := Color(0.32, 0.32, 0.32)
const RAIL := Color(1.0, 1.0, 1.0, 0.16)

## tiles to its other place, negative is up
@export var travel := -12.0
## tiles
@export var width := 3
@export var clock: WarpClock
@export_range(1, 16) var every := 1
## which of them
@export_range(0, 15) var on_clack := 0
## seconds on the way
@export var move_time := 1.0

var share := 0.0

var _goal := 0.0
var _home := Vector2.ZERO
var _armed := false


func _ready() -> void:
	_home = position
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	var size := Vector2(width * TILE, THICK)
	var rect := RectangleShape2D.new()
	rect.size = size
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	$Iron.polygon = PackedVector2Array([-size / 2.0, Vector2(size.x, -size.y) / 2.0, size / 2.0, Vector2(-size.x, size.y) / 2.0])
	$Iron.color = IRON
	$Rail.position = _home
	$Rail.draw.connect(_draw_rail)
	$Rail.queue_redraw()
	clock.swapped.connect(_on_clack)
	_armed = _moves_on(1)
	set_physics_process(false)


func reset() -> void:
	share = 0.0
	_goal = 0.0
	_armed = _moves_on(1)
	position = _home
	reset_physics_interpolation()
	set_physics_process(false)
	queue_redraw()


func _moves_on(clack: int) -> bool:
	return clack % every == on_clack % every


func _on_clack(_group: int) -> void:
	if _moves_on(clock.beats):
		_goal = 1.0 - _goal
		set_physics_process(true)
	_armed = _moves_on(clock.beats + 1)
	queue_redraw()


func _physics_process(delta: float) -> void:
	share = move_toward(share, _goal, delta / move_time)
	position = _home + Vector2(0.0, travel * TILE * (1.0 - cos(PI * share)) / 2.0)
	if share == _goal:
		set_physics_process(false)


func _draw() -> void:
	var half := width * TILE / 2.0
	draw_line(Vector2(-half, -THICK / 2.0 + 0.5), Vector2(half, -THICK / 2.0 + 0.5), Color.WHITE, 1.0)
	if not _armed:
		return
	# the way it goes on the next clack
	var way := signf(travel) * (1.0 if _goal == 0.0 else -1.0)
	var tip := Vector2(0.0, way * 3.0)
	draw_colored_polygon(PackedVector2Array([tip, Vector2(-7.0, -way * 3.0), Vector2(7.0, -way * 3.0)]), Color.WHITE)


func _draw_rail() -> void:
	var rail: Node2D = $Rail
	for side: float in [-1.0, 1.0]:
		var x := side * (width * TILE / 2.0 - 2.0)
		rail.draw_line(Vector2(x, 0.0), Vector2(x, travel * TILE), RAIL, 1.0)
		rail.draw_line(Vector2(x - 3.0, travel * TILE), Vector2(x + 3.0, travel * TILE), RAIL, 1.0)
