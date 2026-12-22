class_name CanvasBoard
extends AnimatableBody2D
## Stretched canvas, from its left end. It sinks under the one who walks on it and rises over the one who walks on its other side, head down. With both on it it floats.

const TILE := 16.0
const FEET := 3.0
const TOUCHES := 6.0
const PLANK := 8.0
const EDGE := 8.0
## px it is over his feet and he still steps up, and s until it moves at full speed
const STEP := 12.0
const SKIN := 0.1
const YIELDS := 0.35

@export var house: TurnedSet
## tiles
@export var length := 30
## px from the side he walks on down to the other one, below 0 the other one is over him and both face each other
@export var other_side := 16.0
## px/s under a weight and back when nobody is on it
@export var gives := 96.0
@export var comes_home := 48.0
## seconds a weight counts after its last touch
@export var counts_for := 0.8
## px it can go either way
@export var travel := 144.0

## px below its place
var sunk := 0.0

var _home := Vector2.ZERO
## in the take
var _first_home := Vector2.ZERO
var _over := 0.0
var _under := 0.0
var _speed := 0.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	# after the puppets, before him
	process_physics_priority = -5
	_first_home = global_position
	_home = global_position
	var box := RectangleShape2D.new()
	box.size = Vector2(length * TILE, PLANK)
	_shape.shape = box
	house.went_back.connect(_set_back)


## in the take he walks on it in this height, px below its place
func depth_of(place: Vector2) -> float:
	return place.y + FEET - _first_home.y + other_side / 2.0


## place of the take
func bears(place: Vector2) -> bool:
	return _is_along(place.x) and absf(depth_of(place)) <= travel + TOUCHES


## px a puppet has to be moved, in the take's own way up, to stand on it now
func shift_for(place: Vector2) -> float:
	return -sunk - depth_of(place)


func _physics_process(delta: float) -> void:
	_over = counts_for if _is_on_it(house.stage.player) else maxf(_over - delta, 0.0)
	_under = counts_for if _is_walked_under() else maxf(_under - delta, 0.0)
	if _over > 0.0 or _under > 0.0:
		_speed = move_toward(_speed, gives * (float(_over > 0.0) - float(_under > 0.0)), gives / YIELDS * delta)
		sunk = clampf(sunk + _speed * delta, -travel, travel)
	else:
		_speed = 0.0
		sunk = move_toward(sunk, 0.0, comes_home * delta)
	global_position = _home + Vector2(0.0, sunk)
	_let_step_up(house.stage.player)


func _set_back() -> void:
	sunk = 0.0
	_over = 0.0
	_under = 0.0
	_speed = 0.0
	_go_over()
	reset_physics_interpolation()


func _go_over() -> void:
	_home = house.mirror * _first_home if house.is_turned else _first_home
	global_position = _home + Vector2(0.0, sunk)
	_shape.global_transform = Transform2D(0.0, global_position + Vector2(length * TILE, PLANK - other_side) / 2.0)
	queue_redraw()


## onto it, also out of the air, and from its end onto what lies beside it
func _let_step_up(player: Player) -> void:
	var step := player.global_position.y + FEET - global_position.y + other_side / 2.0
	if player.velocity.y < 0.0 or not _is_along(player.global_position.x) or step < -TOUCHES:
		return
	if step < SKIN and player.is_on_floor() and player.is_on_wall():
		step = sunk
	if step <= SKIN or step > STEP:
		return
	if player.test_move(player.global_transform, Vector2(0.0, -step)):
		# his head is at the ceiling
		_speed = 0.0
		sunk += step
		global_position.y += step
	else:
		player.global_position.y -= step


func _is_on_it(player: Player) -> bool:
	var feet := player.global_position.y + FEET
	return player.is_on_floor() and _is_along(player.global_position.x) and absf(feet - global_position.y + other_side / 2.0) < TOUCHES


func _is_walked_under() -> bool:
	for puppet in house.stage.cast.puppets:
		if puppet is TurnedPuppet and (puppet as TurnedPuppet).walks_on() == self:
			return true
	return false


func _is_along(x: float) -> bool:
	return x > _first_home.x - EDGE and x < _first_home.x + length * TILE + EDGE


func _draw() -> void:
	var half := other_side / 2.0
	var long := length * TILE
	for side: float in [-half, half - PLANK]:
		draw_rect(Rect2(0.0, side, long, PLANK), Color(0.62, 0.5, 0.4))
		draw_rect(Rect2(0.0, side, long, PLANK), Color(0.8, 0.68, 0.55), false, 1.0)
	for i in range(0, length + 1, 5):
		draw_line(Vector2(i * TILE, -half), Vector2(i * TILE, half), Color(0.8, 0.68, 0.55, 0.6), 2.0)
