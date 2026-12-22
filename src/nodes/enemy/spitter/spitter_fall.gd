class_name SpitterFall
extends RefCounted
## its own shot goes down its throat. it stands for a moment, the legs give way, the neck buckles and the skull comes down last

const Weight := SpitterBody.Weight
const STANDS := 0.2
const SWALLOWS := 0.13
const LATE: PackedFloat32Array = [0.0, 0.0]
const BURSTS := 1.4
## how the skull falls and tips over ahead (px/s², px/s), and how it jumps when it is down (px/s)
const HEAVY := 1500.0
const TIPS := 190.0
const JUMPS := Vector2(60.0, -70.0)
## the neck folds in that time, then the skull tips over fully (s)
const FOLDS := Vector2(0.08, 0.14)
## the joints of a neck that lies are so high above the ground
const THICK := Vector2(0.0, -2.2)
const FEET: PackedFloat32Array = [8.0, -13.0]
const SLIDES := 70.0
## shot in a jump it flies on and comes down (px/s²), its place is so high above its feet and so far from a wall (px)
const GRAVITY := 1300.0
const HIGH := 7.0
const DEEP := 600.0

var lies := false

var _links: Links
var _way := 1.0
## when its legs give way (s)
var _gives := STANDS
var _rate := Vector2.ZERO
var _flies := false
## how fast its skull falls (px/s), and is it down, from then on the neck is a chain
var _drops := 0.0
var _is_down := false
var _probe: TerrainProbe


func _init(way: float, probe: TerrainProbe) -> void:
	_way = way
	_probe = probe
	_links = Links.new(SpitterNeck.LINKS, SpitterNeck.LINK, probe)
	_links.slides = 0.9


## the place on the ground below, INF if there is none
static func grounded(place: Vector2, probe: TerrainProbe) -> Vector2:
	var under := probe.cast(place, place + Vector2(0.0, DEEP))
	return Vector2.INF if under == null else Vector2(place.x, under.point.y - HIGH)


func put_down(chest: Vector2) -> void:
	_links.lay(chest, Vector2(_way, 0.0), 40.0)
	_is_down = true


func fly_on(rate: Vector2) -> void:
	_rate = rate
	_flies = true


func is_up() -> bool:
	return _flies


## its next place, on the ground its legs give way
func sink(place: Vector2, since: float, delta: float) -> Vector2:
	_gives = maxf(STANDS, since)
	_rate.y += GRAVITY * delta
	var to := place + _rate * delta
	if _probe.cast(place, Vector2(to.x + signf(_rate.x) * HIGH, place.y)) != null:
		_rate.x = 0.0
		to.x = place.x
	var under := _probe.cast(Vector2(to.x, place.y), to + Vector2(0.0, HIGH))
	if under == null:
		return to
	_flies = false
	return Vector2(to.x, under.point.y - HIGH)


func stands(since: float) -> bool:
	return since < _gives and not lies


## true in the tick it comes down
func step(weights: Weights, legs: LegSet, seat: Vector2, since: float, delta: float) -> bool:
	var fell := lies
	if not stands(since):
		weights.fall(since - _gives, LATE, delta)
		for i in 2:
			legs.drag(i, move_toward(legs.feet[i].position.x, seat.x + FEET[i] * _way, SLIDES * delta), 0.0, seat)
		lies = lies or weights.at[Weight.BODY].y >= weights.goals[Weight.BODY].y - 0.1
	return lies and not fell


## true in the tick its skull comes down
func bend_neck(neck: SpitterNeck, chest: Vector2, seat: Vector2, weights: Weights, since: float, delta: float) -> bool:
	if stands(since):
		neck.swing(chest, seat, weights)
		return false
	var fell := _is_down
	if not _is_down:
		_buckle(neck, chest, seat, weights, since - _gives, delta)
	if _is_down:
		_links.step(chest - THICK, delta)
		for i in neck.joints.size():
			neck.joints[i] = _links.at[i] + THICK
		neck.joints[SpitterNeck.LINKS] += THICK
		var last := _links.at[SpitterNeck.LINKS] - _links.at[SpitterNeck.LINKS - 1]
		weights.goals[Weight.FACE].x = atan2(last.y, last.x * _way)
	return _is_down and not fell


func _buckle(neck: SpitterNeck, chest: Vector2, seat: Vector2, weights: Weights, falls: float, delta: float) -> void:
	var skull := neck.joints[SpitterNeck.LINKS]
	_drops += HEAVY * delta
	var to := skull + Vector2(TIPS * _way * minf(falls / FOLDS.y, 1.0), _drops) * delta
	neck.follow(chest, seat, weights, to, smoothstep(0.0, FOLDS.x, falls), SpitterNeck.BUCKLED, _way)
	var hangs := to.y > chest.y and chest.distance_to(to) > SpitterNeck.LONG
	if to.y < seat.y + THICK.y * 2.0 and not hangs and _probe.cast(skull, to) == null:
		return
	_is_down = true
	for i in neck.joints.size():
		_links.at[i] = Vector2(neck.joints[i].x, minf(neck.joints[i].y - THICK.y, seat.y - 1.0))
	_links.hush()
	_links.throw(JUMPS * Vector2(_way, 1.0), delta)
