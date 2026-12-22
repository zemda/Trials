class_name WispRoom
extends RefCounted
## walls, floor and ceiling around it, no part of it goes through them

const FAR := 34.0
const OFF := 0.5

var low := -Vector2.INF
var high := Vector2.INF


func clear() -> void:
	low = -Vector2.INF
	high = Vector2.INF


## it swims home through walls: what stands between it and there does not count
func feel(probe: TerrainProbe, place: Vector2, home: Vector2) -> void:
	clear()
	for axis in 2:
		var way := Vector2.ZERO
		way[axis] = FAR
		var hit := probe.cast(place, place + way)
		if hit != null and home[axis] < hit.point[axis]:
			high[axis] = hit.point[axis] - OFF
		hit = probe.cast(place, place - way)
		if hit != null and home[axis] > hit.point[axis]:
			low[axis] = hit.point[axis] + OFF
