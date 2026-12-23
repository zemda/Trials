class_name RigRoom
extends RefCounted

const SIGHT := 26.0
const HEIGHT := 26.0
const GIVE := 10.0
const CLOSING := 120.0
const STILL_AFTER := 10
const STILL_LOOK := 3

var open := true

var _probe: TerrainProbe
var _looked_from := Vector2.INF
var _still := 0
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


func fit(x: float, half: float) -> float:
	return x if open else _between(x, _walls[0] - _give[0] + half, _walls[1] + _give[1] - half)


func aside(x: float) -> float:
	return 0.0 if open else _between(x, _walls[0] + RigSpine.HALF_HEAD, _walls[1] - RigSpine.HALF_HEAD) - x


static func _between(x: float, low: float, high: float) -> float:
	return clampf(x, low, high) if low <= high else (low + high) * 0.5
