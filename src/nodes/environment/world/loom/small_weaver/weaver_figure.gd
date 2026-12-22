class_name WeaverFigure
extends Node2D
## Grey stand-in: a round body on six legs that walk with the ground it covers and fold when it ducks.

## px of ground for one step
@export var stride := 9.0

var _down := RigSpring.new(5.0, 0.6)
var _last := Vector2.INF
var _phase := 0.0
var _moving := true

@onready var _body: Node2D = $Body
@onready var _legs: Node2D = $Legs


func step(delta: float, low: bool) -> void:
	var moved := 0.0 if _last == Vector2.INF else global_position.distance_to(_last)
	_last = global_position
	var target := 1.0 if low else 0.0
	var moving := moved > 0.01 or _down.value != target or _down.velocity != 0.0
	# one more pass after it stops puts the feet down
	if not moving and not _moving:
		return
	_moving = moving
	var down := _down.step(target, delta)
	_phase += moved / stride * PI
	_body.position.y = lerpf(-9.0, -4.0, down)
	for i in _legs.get_child_count():
		var leg: Line2D = _legs.get_child(i)
		var side := -1.0 if i < 3 else 1.0
		var hip := Vector2(side * 4.0, _body.position.y)
		var lift := maxf(sin(_phase + i * PI), 0.0) * 3.0 if moved > 0.01 else 0.0
		var foot := Vector2(side * (7.0 + i % 3 * 3.0), -lift)
		leg.set_point_position(0, hip)
		leg.set_point_position(1, (hip + foot) * 0.5 + Vector2(side * 2.0, -5.0 + down * 3.0))
		leg.set_point_position(2, foot)


func nod() -> void:
	_down.velocity += 5.0


func face(way: float) -> void:
	if way != 0.0:
		scale.x = signf(way)


## upside down when it lies on its back
func turn_over(on: bool) -> void:
	scale.y = -1.0 if on else 1.0
	position.y = -14.0 if on else 0.0


func settle() -> void:
	_down.snap(0.0)
	_last = Vector2.INF
	_moving = true
	turn_over(false)
