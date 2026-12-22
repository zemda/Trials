class_name Weights
extends RefCounted
## all weights of a body in one loop, each two numbers on springs of their own

const STILL := 0.6
const WEIGHT := 900.0
const BOUNCE := 0.12
## px/s a fallen weight gives sideways
const SLUMP := 45.0

## from the place of the body
var at := PackedVector2Array()
var rate := PackedVector2Array()
var goals := PackedVector2Array()
## so many of the first ones no spring holds any more
var loose := 0

var _springs: PackedVector4Array
var _feels: PackedVector2Array
var _haste := 0.0
var _delta := 0.0
## RigSpring.motion_over() of each
var _kept := PackedVector2Array()
var _gained := PackedVector2Array()
var _pulled := PackedVector2Array()
var _left := PackedVector2Array()


func _init(springs: PackedVector4Array, feels: PackedVector2Array) -> void:
	_springs = springs
	_feels = feels
	for each: PackedVector2Array in [at, rate, goals, _kept, _gained, _pulled, _left]:
		each.resize(springs.size())


func settle() -> void:
	loose = 0
	at = goals.duplicate()
	rate.fill(Vector2.ZERO)


## jolt is how much faster the body got since the last tick
func step(jolt: Vector2, haste: float, delta: float) -> void:
	if haste != _haste or delta != _delta:
		_solve(haste, delta)
	for i in range(loose, at.size()):
		var goal := goals[i]
		var off := at[i] - goal
		var going := rate[i] - jolt * _feels[i]
		at[i] = goal + _kept[i] * off + _gained[i] * going
		rate[i] = _pulled[i] * off + _left[i] * going


## the first ones let go one after the other and drop to their goals
func fall(since: float, late: PackedFloat32Array, delta: float) -> void:
	loose = late.size()
	for i in late.size():
		if since < late[i]:
			continue
		var going := rate[i].y + WEIGHT * delta
		var down := at[i].y + going * delta
		if down > goals[i].y:
			down = goals[i].y
			going *= -BOUNCE
		at[i] = Vector2(move_toward(at[i].x, goals[i].x, SLUMP * delta), down)
		rate[i] = Vector2(0.0, going)


## no further that way than room and no lower than lowest
func keep(which: int, way: float, room: float, lowest: float) -> void:
	if at[which].x * way > room:
		at[which].x = room * way
		rate[which].x = way * minf(rate[which].x * way, 0.0)
	if at[which].y > lowest:
		at[which].y = lowest
		rate[which].y = minf(rate[which].y, 0.0)


func hush() -> void:
	for i in rate.size():
		rate[i] *= STILL


func _solve(haste: float, delta: float) -> void:
	_haste = haste
	_delta = delta
	for i in _springs.size():
		var spring := _springs[i]
		var across := RigSpring.motion_over(spring.x * haste, spring.z, delta)
		var up := RigSpring.motion_over(spring.y * haste, spring.w, delta)
		_kept[i] = Vector2(across.x, up.x)
		_gained[i] = Vector2(across.y, up.y)
		_pulled[i] = Vector2(across.z, up.z)
		_left[i] = Vector2(across.w, up.w)
