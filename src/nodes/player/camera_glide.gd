class_name CameraGlide
extends RefCounted
## Takes the middle of the view from where it is to where it should be, softly and never against his way.

## px/s it goes faster than he does, and how fast it gets there
const SPEED := 430.0
const GATHERS := 1700.0
## times that along his way when he runs at the border of the picture
const HURRIES := 3.0
## px/s he goes the other way and it waits for him
const AGAINST := 60.0
## px between him and the border of the picture
const MARGIN := Vector2(40.0, 110.0)
## share of what he is over it that it makes up in a second
const MAKES_UP := 8.0

var at := Vector2.ZERO

var _speed := Vector2.ZERO
var _side := Vector2.ZERO
var _goes: Array[bool] = [false, false]


func start(from: Vector2, speed: Vector2) -> void:
	at = from
	_speed = speed
	turn()


## to another place from here on
func turn() -> void:
	_side = Vector2.ZERO
	_goes.fill(true)


## it is there, but the place itself is about to go on
func wait(axis: int) -> void:
	if not _goes[axis]:
		_side[axis] = 0.0
		_goes[axis] = true


func stop() -> void:
	_goes.fill(false)


func is_going() -> bool:
	return _goes[Vector2.AXIS_X] or _goes[Vector2.AXIS_Y]


func goes_along(axis: int) -> bool:
	return _goes[axis]


## `drift` is how fast the place itself moves, `him` and `his` where he is and how fast he goes
func step(place: Vector2, drift: Vector2, him: Vector2, his: Vector2, half: Vector2, delta: float) -> void:
	for axis in 2:
		if _goes[axis]:
			var before := at[axis]
			var reach := half[axis] - MARGIN[axis]
			var over := maxf(absf(him[axis] - his[axis] * delta - before) - reach, 0.0)
			var gains := GATHERS * delta
			if axis == Vector2.AXIS_X:
				gains *= clampf(1.0 + (HURRIES - 1.0) * (him.x - before) * signf(his.x) / half.x, 1.0, HURRIES)
			_step(axis, place[axis], drift[axis], his[axis], gains, delta)
			_keep_in(axis, before, place[axis], him[axis], reach + over * (1.0 - MAKES_UP * delta))
		else:
			at[axis] = place[axis]
			_speed[axis] = drift[axis]


func _step(axis: int, place: float, drift: float, his: float, gains: float, delta: float) -> void:
	var way := place - at[axis]
	var side := signf(way)
	if side == 0.0 or side == -_side[axis]:
		_arrive(axis, place)
		return
	_side[axis] = side
	var most := SPEED + maxf(his * side, 0.0)
	if axis == Vector2.AXIS_Y:
		most = minf(most, SPEED)
	elif his * side < -AGAINST:
		most = 0.0
	var wanted := side * clampf(drift * side + sqrt(2.0 * GATHERS * absf(way)), 0.0, most)
	_speed[axis] = move_toward(_speed[axis], wanted, gains)
	at[axis] += _speed[axis] * delta
	if (place - at[axis]) * side <= 0.0:
		_arrive(axis, place)


func _arrive(axis: int, place: float) -> void:
	at[axis] = place
	_goes[axis] = false


# never past him, and never back for him
func _keep_in(axis: int, before: float, place: float, him: float, reach: float) -> void:
	at[axis] = clampf(clampf(at[axis], him - reach, him + reach), minf(before, place), maxf(before, place))
	_goes[axis] = at[axis] != place
