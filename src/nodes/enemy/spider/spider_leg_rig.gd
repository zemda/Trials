class_name SpiderLegRig
extends RefCounted
## Hips, feet and knees of eight legs, 0-3 near and 4-7 far, each from the +s end, and which way each knee bends.

enum Mode { PLANTED, STEPPING, FREE }

const COUNT := 8
const UPPER := 14.0
const LOWER := 17.0
const REST: Array[float] = [22.0, 12.0, -12.0, -22.0, 18.0, 9.0, -9.0, -18.0]
const HIP_ALONG: Array[float] = [3.0, 1.5, -1.5, -3.0, 2.5, 1.0, -1.0, -2.5]
const HIP_UP: Array[float] = [-1.0, -1.0, -1.0, -1.0, 0.0, 0.0, 0.0, 0.0]
const SIDE_HYSTERESIS := 0.2
const SIDE_MARGIN := 1.0
const CLEAR := 3.0
const BEND_RATE := 16.0
const FOLDS: Array[float] = [0.75, 0.5, 0.25]

var surface: SpiderSurface
var mode := PackedInt32Array()
var foot := PackedVector2Array()
var hip := PackedVector2Array()
var hint := PackedInt32Array()
var side := PackedFloat32Array()
var _open := PackedFloat32Array()
var _bend := PackedFloat32Array()
var _poles := PackedVector2Array()


func _init() -> void:
	mode.resize(COUNT)
	foot.resize(COUNT)
	hip.resize(COUNT)
	hint.resize(COUNT)
	side.resize(COUNT)
	side.fill(1.0)
	_open.resize(COUNT)
	_open.fill(1.0)
	_bend.resize(COUNT)
	_bend.fill(1.0)
	_poles.resize(COUNT)


static func knee(from: Vector2, to: Vector2, bend_side: float) -> Vector2:
	var reach := to - from
	var distance := reach.length()
	var direction := reach / distance if distance > 0.0001 else Vector2.DOWN
	distance = clampf(distance, absf(UPPER - LOWER) + 0.01, UPPER + LOWER - 0.001)
	var along := (UPPER * UPPER - LOWER * LOWER + distance * distance) / (2.0 * distance)
	var across := sqrt(maxf(UPPER * UPPER - along * along, 0.0))
	return from + direction * along + Vector2(-direction.y, direction.x) * across * bend_side


static func reached_foot(from: Vector2, to: Vector2, bend_side: float) -> Vector2:
	var joint := knee(from, to, bend_side)
	var lower := to - joint
	return joint + lower.limit_length(LOWER)


func place_hips(hub: Vector2, along: Vector2, up: Vector2) -> void:
	for i in COUNT:
		hip[i] = hip_at(i, hub, along, up)


static func hip_at(leg: int, hub: Vector2, along: Vector2, up: Vector2) -> Vector2:
	return hub + along * HIP_ALONG[leg] + up * HIP_UP[leg]


## How far the knee bends out from the hip-foot line and to which side, -1 to 1.
func bend(i: int) -> float:
	return _bend[i]


## Picks the way every knee bends: free ones away from the head, or up while bracing, and planted ones clear of the outline below `ground`.
func pick_sides(head: Vector2, hub: Vector2, up: Vector2, bracing: bool, ground: Vector2, ground_up: Vector2, force: bool, delta: float) -> void:
	for i in COUNT:
		if mode[i] == Mode.FREE:
			_poles[i] = -head * 0.8 + (foot[i] - hub).normalized() * 0.4 if not bracing else up
	if force:
		side.fill(0.0)
	_choose_free_sides()
	if surface != null:
		_choose_surface_sides(ground, ground_up, force)
	_update_bends(force, delta)


## Bends each free knee towards its pole, keeping the old side near the switch line.
func _choose_free_sides() -> void:
	for i in COUNT:
		if mode[i] != Mode.FREE:
			continue
		var reach := foot[i] - hip[i]
		if reach.length_squared() < 0.0001:
			continue
		var lean := reach.normalized().cross(_poles[i].normalized())
		if absf(lean) > SIDE_HYSTERESIS or signf(lean) == side[i] or side[i] == 0.0:
			side[i] = 1.0 if lean > 0.0 else -1.0
		if surface != null and surface.is_solid(knee(hip[i], foot[i], side[i])) and not surface.is_solid(knee(hip[i], foot[i], -side[i])):
			side[i] = -side[i]


## Bends front knees forward and rear ones back unless that nears the ground or a tile; a leg that fits neither way folds out of the screen.
func _choose_surface_sides(ground: Vector2, up: Vector2, force: bool) -> void:
	var forward := Vector2(-up.y, up.x)
	for i in COUNT:
		if mode[i] == Mode.FREE:
			_open[i] = 1.0
			continue
		var normal: Vector2 = surface.normals[hint[i]]
		var reach := foot[i] - hip[i]
		var distance := clampf(reach.length(), absf(UPPER - LOWER) + 0.01, UPPER + LOWER - 0.001)
		var direction := reach.normalized() if reach.length_squared() > 0.0001 else -up
		var along := (UPPER * UPPER - LOWER * LOWER + distance * distance) / (2.0 * distance)
		var middle := hip[i] + direction * along
		var across := Vector2(-direction.y, direction.x) * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
		var natural := 1.0 if across.dot(forward) * REST[i] >= 0.0 else -1.0
		var outside := (foot[i] - ground).dot(up) < -0.5
		var natural_clearance := _clearance(middle + across * natural, ground, up, foot[i], normal, outside)
		var other_clearance := _clearance(middle - across * natural, ground, up, foot[i], normal, outside)
		var needed := CLEAR + (SIDE_MARGIN if side[i] != natural and not force else 0.0)
		var wanted := natural if natural_clearance >= needed or natural_clearance >= other_clearance else -natural
		var open := 1.0
		if surface.is_solid(middle + across * wanted):
			if not surface.is_solid(middle - across * wanted):
				wanted = -wanted
			else:
				open = _open_fold(i, wanted)
		side[i] = wanted
		_open[i] = open


static func _clearance(joint: Vector2, ground: Vector2, up: Vector2, at: Vector2, normal: Vector2, outside: bool) -> float:
	var above_body := (joint - ground).dot(up)
	var above_foot := (joint - at).dot(normal)
	return maxf(above_body, above_foot) if outside else minf(above_body, above_foot)


func _open_fold(i: int, toward: float) -> float:
	for scale in FOLDS:
		if not surface.is_solid(knee(hip[i], foot[i], toward * scale)):
			return scale
	return 0.0


## Swings each knee to its side through the hip-foot line instead of popping across, unless the swing would pass through a tile.
func _update_bends(force: bool, delta: float) -> void:
	for i in COUNT:
		var target := side[i] * _open[i]
		if force:
			_bend[i] = target
			continue
		_bend[i] = move_toward(_bend[i], target, delta * BEND_RATE)
		if _bend[i] != target and surface != null and surface.is_solid(knee(hip[i], foot[i], _bend[i])):
			_bend[i] = target
