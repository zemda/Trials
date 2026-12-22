class_name WormLeg
extends StaticBody2D
## the back of a worm on one straight piece of its line, it stands still and carries like a conveyor

var _start := 0.0
var _end := 0.0
var _from := Vector2.ZERO
var _along := Vector2.ZERO
var _solid := Vector2.ZERO
var _points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

@onready var _collision: CollisionShape2D = $Shape
@onready var _shape: ConvexPolygonShape2D = _collision.shape


func lay(from: Vector2, to: Vector2, start: float) -> void:
	_from = from
	_along = from.direction_to(to)
	_start = start
	_end = start + from.distance_to(to)
	_solid = Vector2.ZERO
	_collision.disabled = true


func spans(from: float, to: float) -> bool:
	return from >= _start and to <= _end


func carry(pace: float) -> void:
	constant_linear_velocity = _along * pace


## solid from one distance along the line to another
func cover(back: float, front: float) -> void:
	var solid := Vector2(clampf(back, _start, _end), clampf(front, _start, _end))
	if solid == _solid:
		return
	_solid = solid
	_collision.disabled = solid.y - solid.x < 1.0
	if _collision.disabled:
		return
	var tail := _from + _along * (solid.x - _start)
	var head := _from + _along * (solid.y - _start)
	_points[0] = tail
	_points[1] = tail + Vector2.UP * Worm.HEIGHT
	_points[2] = head + Vector2.UP * Worm.HEIGHT
	_points[3] = head
	_shape.points = _points
