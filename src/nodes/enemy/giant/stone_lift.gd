class_name StoneLift
extends AnimatableBody2D
## A hand of stone as floor. It grinds up and down, and stops when there is stone over the head of whoever stands on it.

## px/s with which it comes to its end
const SLOWEST := 12.0
## px, one that stops a hair lower would be a step he cannot walk off
const ARRIVED := 1.5

## s until it goes at full speed
@export var wind_up := 0.7
## px between two jerks of the grinding stone, and how much of the speed they take
@export var notch := 26.0
@export_range(0.0, 1.0) var grind := 0.3
## of its floor
@export var size := Vector2(176.0, 44.0)
## px he may be over it and still be carried
@export var headroom := 96.0

## px over its first place
var height := 0.0
var pace := 0.0

# he is carried a tick late, so the stone is drawn where his feet are
var _shown := 0.0

@onready var _home := position


func climb(to: float, fastest: float, delta: float, who: Player) -> void:
	_shown = height
	var way := to - height
	var brake := fastest / wind_up
	# slows down before the end, sqrt(2as)
	var most := minf(fastest, sqrt(2.0 * brake * absf(way)) + SLOWEST)
	pace = move_toward(pace, signf(way) * most, brake * delta)
	if absf(way) < ARRIVED:
		pace = 0.0
		height = to
	var jerk := 1.0 - grind * (0.5 + 0.5 * cos(height * TAU / notch))
	var step := pace * jerk * delta
	if step > 0.0 and holds(who) and who.test_move(who.global_transform, Vector2.UP * (step + 2.0)):
		pace = 0.0
		step = 0.0
	height += step if absf(step) < absf(to - height) else to - height
	_place()


## stone that is looked at stands in the same tick
func halt() -> void:
	pace = 0.0
	_shown = height


func holds(who: Player) -> bool:
	var body := who.body_rect()
	return not who.is_dead and over_floor(Vector2(body.get_center().x, body.end.y), headroom)


## px above its floor count too
func over_floor(point: Vector2, above: float) -> bool:
	var top := floor_line()
	return Rect2(top.position - Vector2(0.0, above), Vector2(top.size.x, above + 8.0)).has_point(point)


## its floor in the world, without height
func floor_line() -> Rect2:
	return Rect2(global_position, Vector2(size.x, 0.0))


## the height one stands at
func top() -> float:
	return global_position.y


## where the arm holds it
func wrist() -> Vector2:
	return _home + Vector2(size.x, size.y * 0.5 - _shown)


func reset() -> void:
	height = 0.0
	_place()
	halt()
	reset_physics_interpolation()


func _place() -> void:
	position = _home + Vector2.UP * height
	# or he would still stand on where it was
	force_update_transform()
