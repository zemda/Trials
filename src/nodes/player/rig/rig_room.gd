class_name RigRoom
extends RefCounted
## the walls beside the body, so no part of the figure ends up inside one

const SIGHT := 26.0
## of the middle of the head over the soles
const HEIGHT := 26.0
## how deep a wall that comes into sight still lets him in (px), and how fast that closes (px/s)
const GIVE := 10.0
const CLOSING := 120.0
## once he stands still he only looks now and then, in case something comes at him (ticks)
const STILL_AFTER := 10
const STILL_LOOK := 3

## no wall on either side
var open := true

var _probe: TerrainProbe
var _looked_from := Vector2.INF
var _still := 0
## x of the wall on the left and on the right
var _walls := PackedFloat32Array([-INF, INF])
var _give := PackedFloat32Array([GIVE, GIVE])


func _init(probe: TerrainProbe) -> void:
	_probe = probe


func reset() -> void:
	_walls[0] = -INF
	_walls[1] = INF
	_give.fill(GIVE)
	_still = 0
	open = true


func look(stand: Vector2, delta: float, known := NAN) -> void:
	_still = _still + 1 if stand == _looked_from else 0
	if _still > STILL_AFTER and _still % STILL_LOOK > 0:
		return
	_looked_from = stand
	var from := stand - Vector2(0.0, HEIGHT)
	for side in 2:
		var out := 1.0 if side == 1 else -1.0
		var at := _probe.wall_at(from, out * SIGHT)
		if (known - stand.x) * out > 0.0 and absf(known - stand.x) < absf(at - stand.x):
			at = known
		if is_finite(at):
			_walls[side] = at
			_give[side] = maxf(_give[side] - CLOSING * delta, 0.0)
		else:
			_give[side] = minf(_give[side] + CLOSING * delta, GIVE)
			if _give[side] == GIVE:
				_walls[side] = at
	open = is_inf(_walls[0]) and is_inf(_walls[1])


func wall(way: float) -> float:
	return _walls[int(way > 0.0)]


## where something this wide fits next to x
func fit(x: float, half: float) -> float:
	return x if open else _between(x, _walls[0] - _give[0] + half, _walls[1] + _give[1] - half)


## how far to step aside to have room for the head
func aside(x: float) -> float:
	return 0.0 if open else _between(x, _walls[0] + RigSpine.HALF_HEAD, _walls[1] - RigSpine.HALF_HEAD) - x


static func _between(x: float, low: float, high: float) -> float:
	return clampf(x, low, high) if low <= high else (low + high) * 0.5
