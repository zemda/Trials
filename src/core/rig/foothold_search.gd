class_name FootholdSearch
extends RefCounted
## ground where a step should land, or else the nearest edge on the way back to the body

const EDGE_STEPS := 10
const EDGE_STEP := 4.0

var _probe: TerrainProbe
var _drop := 0.0


func _init(probe: TerrainProbe, drop: float) -> void:
	_probe = probe
	_drop = drop


func near(x: float, stand: Vector2) -> TerrainProbe.Contact:
	for n in EDGE_STEPS + 1:
		var at := move_toward(x, stand.x, EDGE_STEP * n)
		var hit := _probe.cast(Vector2(at, stand.y - _drop), Vector2(at, stand.y + _drop))
		if hit != null and hit.normal.y < -0.5:
			return hit
		if at == stand.x:
			break
	return null
