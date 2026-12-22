class_name Swarm
extends RefCounted
## many small bodies in the air, each on a spring of its own. every tick somebody says which of them do what

enum Flight { LOOSE, FIRM, CALM }

## a spring pulls no harder than from so far off (px), so whoever is late only flies
const FAR: PackedFloat32Array = [26.0, 9.0, 12.0]
## round a body that far apart nothing is left open
const GOLDEN := 2.3999632

## in the world: where they are, were a tick ago and want to be
var at := PackedVector2Array()
var was := PackedVector2Array()
var goals := PackedVector2Array()
var rate := PackedVector2Array()
## 0 to 1, what makes one differ from the next
var own := PackedFloat32Array()
## round something: how far on its way each is (rad), how wide that is (px), how fast it goes (rad/s)
var ways := PackedVector3Array()
## in the mass, from its middle
var places := PackedVector3Array()

var _springs: PackedVector4Array
## RigSpring.motion_over() of each body for each flight
var _motions: Array[PackedVector4Array] = []
var _delta := 0.0


func _init(sheet: SwarmSheet, dice: RandomNumberGenerator) -> void:
	_springs = sheet.springs
	for each: PackedVector2Array in [at, was, goals, rate]:
		each.resize(sheet.sizes.size())
	places.resize(size())
	for i in size():
		own.append(dice.randf())
		ways.append(Vector3(dice.randf() * TAU, sqrt(dice.randf()), dice.randf_range(0.7, 1.4) * (1.0 if dice.randf() < 0.5 else -1.0)))


func size() -> int:
	return at.size()


## these fill a ball evenly, the first ones its middle. nothing is nearer to it than hollow, a share of the whole
func fill(from: int, to: int, wide: float, hollow := 0.0) -> void:
	for i in range(from, to):
		var nth := i - from + 0.5
		var deep := 1.0 - 2.0 * fposmod(nth * 0.7548777, 1.0)
		var across := Vector2.from_angle(nth * GOLDEN) * sqrt(1.0 - deep * deep)
		places[i] = Vector3(across.x, across.y, deep) * wide * pow(lerpf(hollow * hollow * hollow, 1.0, nth / (to - from)), 1.0 / 3.0)


func begin(delta: float) -> void:
	was = at.duplicate()
	if delta != _delta:
		_delta = delta
		_motions = [_solve(Flight.LOOSE), _solve(Flight.FIRM), _solve(Flight.CALM)]


## all are where they want to be at once
func settle() -> void:
	at = goals.duplicate()
	was = goals.duplicate()
	rate.fill(Vector2.ZERO)


func gather(who: PackedInt32Array, middle: Vector2, turned: Basis, air: OpenAir) -> void:
	var from := air.from
	var to := air.to
	for i in who:
		var place := turned * places[i]
		goals[i] = (middle + Vector2(place.x, place.y)).clamp(from, to)
	_pull(who, Flight.FIRM)


## each on its own way round a place, the nearer to it the more there are. a floor throws them back
func circle(who: PackedInt32Array, middle: Vector2, least: Vector2, most: Vector2, quick: float, air: OpenAir) -> void:
	var from := air.from
	var to := air.to
	for i in who:
		var way := _go_on(i, quick)
		var goal := middle + Vector2.from_angle(way.x) * least.lerp(most, way.y * way.y)
		goals[i] = (goal.clamp(from, to) * 2.0 - goal).clamp(from, to)
	_pull(who, Flight.LOOSE)


## along a path, forward on one side of it and back on the other. path is a ring, one place a tick, and the end of it sways
func stream(who: PackedInt32Array, path: PackedVector2Array, latest: int, head: Vector2, wide: float, quick: float, sway: float, air: OpenAir) -> void:
	var length := path.size()
	var side := head.orthogonal()
	for i in who:
		var way := _go_on(i, quick * signf(ways[i].z))
		var back := 0.5 - 0.5 * cos(way.x)
		var there := path[posmod(latest - int(back * (length - 1)), length)]
		goals[i] = (there + head * lerpf(22.0, -16.0, back) + side * (sin(way.x) * wide * (1.1 - back) + sin(sway - back * 4.0) * 9.0 * back)).clamp(air.from, air.to)
	_pull(who, Flight.LOOSE)


## two arms round a place that begin on one side of it and go no lower than that. the first ones reach the furthest
func surround(who: PackedInt32Array, middle: Vector2, from: float, reach: float, wide: float, low: float) -> void:
	for k in who.size():
		var i := who[k]
		var way := _go_on(i, 1.6)
		var turn := reach * (1.0 - float(k) / who.size()) * (1.0 if k % 2 == 0 else -1.0)
		var goal := middle + Vector2.from_angle(from + turn + 0.16 * cos(way.x)) * (wide + 5.0 * sin(way.x))
		goals[i] = Vector2(goal.x, minf(goal.y, middle.y + low))
	_pull(who, Flight.LOOSE)


## down to the goals they already have
func land(who: PackedInt32Array) -> void:
	_pull(who, Flight.CALM)


func _go_on(which: int, quick: float) -> Vector3:
	var way := ways[which]
	way.x += way.z * quick * _delta
	ways[which] = way
	return way


func _pull(who: PackedInt32Array, flight: Flight) -> void:
	var motions := _motions[flight]
	var far := FAR[flight]
	for i in who:
		var motion := motions[i]
		var off := (at[i] - goals[i]).limit_length(far)
		var going := rate[i]
		at[i] += (motion.x - 1.0) * off + motion.y * going
		rate[i] = motion.z * off + motion.w * going


func _solve(flight: Flight) -> PackedVector4Array:
	var spring := _springs[flight]
	var solved := PackedVector4Array()
	for each in own:
		solved.append(RigSpring.motion_over(lerpf(spring.x, spring.y, each), lerpf(spring.z, spring.w, fposmod(each * 7.0, 1.0)), _delta))
	return solved
