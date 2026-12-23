class_name HoundRoom
extends RefCounted

const REACH := 34.0
const AGAIN := 8.0
const TICKS := 16
const SHOULDER := 8.0
const RUMP := -16.0
const LEDGE := Vector2(15.0, 6.0)
const LOW := 17.0
const HIGH := 28.0

var walls := Vector2(-INF, INF)
var roofs := Vector2(-INF, -INF)
var ledge := INF

var _probe: TerrainProbe
var _felt := Vector2.INF
var _tick := 0


func _init(probe: TerrainProbe) -> void:
	_probe = probe


func feel(place: Vector2, way: float, ahead: float) -> void:
	_tick += 1
	if place.distance_squared_to(_felt) < AGAIN * AGAIN and _tick % TICKS != 0:
		return
	_felt = place
	var from := place + Vector2(0.0, -2.0)
	walls = Vector2(_probe.wall_at(from, -REACH), _probe.wall_at(from, REACH))
	var middle := _roof_at(place, SHOULDER * way)
	roofs = Vector2(maxf(middle, _roof_at(place, ahead)), maxf(middle, _roof_at(place, RUMP * way)))


func headroom(seat: Vector2) -> float:
	return clampf(inverse_lerp(LOW, HIGH, seat.y - roofs.x), 0.0, 1.0)


func feel_ledge(seat: Vector2, way: float) -> void:
	ledge = INF
	var behind := seat - Vector2(LEDGE.x * way, 0.0)
	if _probe.cast(behind - Vector2(0.0, LEDGE.y), behind + Vector2(0.0, LEDGE.y)) != null:
		return
	var edge := _probe.cast(behind + Vector2(0.0, 2.0), seat + Vector2(0.0, 2.0))
	if edge != null:
		ledge = absf(edge.point.x - seat.x)


func _roof_at(place: Vector2, aside: float) -> float:
	var from := Vector2(clampf(place.x + aside, walls.x + 1.0, walls.y - 1.0), place.y)
	var hit := _probe.cast(from, from - Vector2(0.0, REACH))
	return -INF if hit == null else hit.point.y
