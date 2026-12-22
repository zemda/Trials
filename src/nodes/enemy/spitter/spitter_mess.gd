class_name SpitterMess
extends RefCounted
## what falls from it: drips after a shot, what it pecks up, dust when it comes down

## it drips between these times after a shot, about so often (s)
const DRIPS := Vector2(0.09, 0.95)
const DRIP := 0.11
const DEEP := 300.0

var _crumbs: Crumbs
var _probe: TerrainProbe
var _dice: RandomNumberGenerator
var _next := 0.0


func _init(crumbs: Crumbs, probe: TerrainProbe, dice: RandomNumberGenerator) -> void:
	_crumbs = crumbs
	_probe = probe
	_dice = dice


func drip(beak: Vector2, since: float, delta: float) -> void:
	if since < DRIPS.x or since > DRIPS.y:
		_next = 0.0
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = DRIP * _dice.randf_range(0.6, 1.5)
	var under := _probe.cast(beak, beak + Vector2(0.0, DEEP))
	_crumbs.drop(beak, Vector2(_dice.randf_range(-6.0, 6.0), 0.0), 0.8, beak.y + DEEP if under == null else under.point.y)


func burst(at: Vector2, count: int, wide: float, high: float) -> void:
	for i in count:
		_crumbs.drop(at + Vector2(_dice.randf_range(-wide, wide), -1.0),
				Vector2(_dice.randf_range(-50.0, 50.0), _dice.randf_range(-high, -10.0)), 0.5, at.y)
