class_name QuillerLoose
extends RefCounted
## a thing it lets go of flies on, turns the way it will lie, and lies

var _place := Burden.new(Vector2.ONE, Vector2.ONE, Rect2())
var _turn: RigSpring
var _rests := 0.0
var _floor := 0.0


func _init(from: Vector2, toward: Vector2, speed: Vector2, rests: float, floor_y: float) -> void:
	_place.snap(from)
	_place.velocity = speed
	_turn = RigSpring.new(2.6, 0.24, toward.angle())
	_rests = rests
	_floor = floor_y


func step(delta: float) -> void:
	_place.value.x += _place.velocity.x * delta
	_place.fall(_floor, delta)
	_turn.step(_turn.value + angle_difference(_turn.value, _rests), delta)


func lie_down() -> void:
	_place.snap(Vector2(_place.value.x, _floor))
	_turn.snap(_turn.value + angle_difference(_turn.value, _rests))


func place() -> Vector2:
	return _place.value


func way() -> Vector2:
	return Vector2.from_angle(_turn.value)
