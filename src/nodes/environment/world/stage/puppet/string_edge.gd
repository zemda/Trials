class_name StringEdge
extends RefCounted
## The edge a string is bent over by what is above its lower end.

const TILE := 16.0
## tiles to each side in which it is looked for
const REACH := 16
const MASK := 1
## px its lower end moves before it is looked for again
const MOVES := 2.0
## px it stays off the edge
const OFF := 1.5

## INF while there is none, and the side of it that is open
var at := Vector2.INF
var side := 0.0
## what is above the lower end, INF when nothing is
var under := Vector2.INF

var _space: PhysicsDirectSpaceState2D
var _from := Vector2.INF


func forget() -> void:
	at = Vector2.INF
	under = Vector2.INF
	_from = Vector2.INF


func look(space: PhysicsDirectSpaceState2D, from: Vector2, top: float) -> void:
	if from.distance_squared_to(_from) < MOVES * MOVES:
		return
	_from = from
	_space = space
	under = _hit(from, Vector2(from.x, top)) if top < from.y else Vector2.INF
	if under == Vector2.INF:
		at = Vector2.INF
	elif not _still_holds(from):
		_find(from)


func _still_holds(from: Vector2) -> bool:
	return at.is_finite() and absf(at.y - under.y) <= OFF and absf(at.x - from.x) < REACH * TILE and _hit(from, at) == Vector2.INF


func _find(from: Vector2) -> void:
	at = Vector2.INF
	for tile in range(1, REACH + 1):
		for way: float in [-1.0, 1.0]:
			var beside := Vector2(from.x + way * tile * TILE, under.y - TILE * 0.25)
			if _is_solid(beside):
				continue
			var end := _hit(beside, Vector2(from.x, beside.y))
			var corner := Vector2(end.x + way * OFF, under.y + OFF)
			if end.is_finite() and _hit(from, corner) == Vector2.INF:
				at = corner
				side = way
				return


func _hit(from: Vector2, to: Vector2) -> Vector2:
	var found := _space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, MASK))
	return Vector2.INF if found.is_empty() else found.position


func _is_solid(point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = MASK
	return not _space.intersect_point(query, 1).is_empty()
