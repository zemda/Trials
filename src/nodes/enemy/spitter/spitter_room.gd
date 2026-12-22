class_name SpitterRoom
extends RefCounted
## where its skull has room: on the ground, under a ceiling, in front of a wall

const Weight := SpitterBody.Weight
## from the joint of the skull to the hook of its beak and to its crown
const TIP := Vector2(14.5, 5.6)
const CROWN := Vector2(1.0, -7.0)
const FLAT := -0.5
## moved less than this it is not felt again (px²)
const STILL := 2.0
## it feels a wall so far beyond its beak, with its neck drawn up it needs no more than that before its feet (px)
const FEELS := 3.0
const LEAST := 8.0

var _probe: TerrainProbe
var _free := Vector2.INF
var _under := Vector2.INF
var _has_ground := false
var _ahead := Vector2.INF
var _room := INF


func _init(probe: TerrainProbe) -> void:
	_probe = probe


## true while its beak rests on the ground, beyond an edge it hangs
func hold_up(weights: Weights, seat: Vector2, way: float) -> bool:
	var tip := TIP.rotated(weights.at[Weight.FACE].x)
	var deep := weights.at[Weight.HEAD].y + tip.y
	if deep <= 0.0:
		return false
	var under := seat + Vector2(weights.at[Weight.HEAD].x + tip.x * way, -4.0)
	if under.distance_squared_to(_under) > STILL:
		_under = under
		_has_ground = _probe.cast(under, under + Vector2(0.0, 8.0)) != null
	if _has_ground:
		weights.at[Weight.HEAD].y -= deep
		weights.rate[Weight.HEAD].y = minf(weights.rate[Weight.HEAD].y, 0.0)
	return _has_ground


## as far as a pose has no room before a wall it becomes the one for that, rushes is how far it still runs
func draw_up(goals: PackedVector2Array, walled: Moment, seat: Vector2, way: float, rushes: float) -> void:
	var skull := goals[Weight.HEAD]
	var needs := skull.x + maxf(TIP.rotated(goals[Weight.FACE].x).x, TIP.y) + FEELS + rushes
	var ahead := seat + Vector2(needs * way, skull.y)
	if ahead.distance_squared_to(_ahead) > STILL:
		_ahead = ahead
		_room = absf(_probe.wall_at(Vector2(seat.x, ahead.y), needs * way) - seat.x)
	if _room < needs:
		var share := minf((needs - _room) / (needs - LEAST), 1.0)
		for i in Weight.GUT:
			goals[i] = goals[i].lerp(walled.places[i], share)


## the nearest place where walls and ceilings let the skull be
func squeeze(chest: Vector2, skull: Vector2, look: float, way: float) -> Vector2:
	if skull.distance_squared_to(_free) < STILL:
		return skull
	var to := skull + _out(chest, skull + TIP.rotated(look) * Vector2(way, 1.0)) + _out(chest, skull + CROWN)
	_free = skull if to == skull else Vector2.INF
	return to


func _out(from: Vector2, to: Vector2) -> Vector2:
	var hit := _probe.cast(from, to)
	if hit == null or hit.normal.y < FLAT:
		return Vector2.ZERO
	return hit.normal * (hit.point - to).dot(hit.normal)
