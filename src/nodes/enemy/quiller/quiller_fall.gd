class_name QuillerFall
extends RefCounted
## its own bolt throws it on its back, and the others in there hold it a hand above the ground

const Weight := QuillerBody.Weight
const LATE: PackedFloat32Array = [0.0, 0.0, 0.0]
const THROWN: PackedVector2Array = [Vector2(0.0, -56.0), Vector2(0.0, -96.0), Vector2(0.0, -90.0)]
const FEET: PackedFloat32Array = [11.5, 7.0]
const HOP := 0.24
const LEDGE := 24
## it needs that much floor behind its feet to lie on (px)
const LIES_ON := 14.0
## its bow lies on both ends, the grip so high above them
const ARCH := 4.8
const FLAT := 1.0
## the bow and a bolt it still held leave its hand that fast, and come down after so many seconds
const BOW_FLIES := Vector2(20.0, -100.0)
const BOLT_FLIES := Vector2(44.0, -80.0)
const FLIES_FOR := 0.32
const DEPTH := 500.0
const DEEP := 6.0

var lies := false

var _rock := RigSpring.new(1.8, 0.2)
var _bow: QuillerLoose
var _bolt: QuillerLoose
var _way := 1.0
var _ground := 0.0
var _shift := 0.0
## in its chest, seen from there
var _wound := Vector2.ZERO
var _wound_turn := 0.0
var _crumbs: Crumbs
var _dice: RandomNumberGenerator


func _init(now: CreatureInput, body: QuillerBody, bow: QuillerBow, bolts: QuillerBolts, probe: TerrainProbe, crumbs: Crumbs, dice: RandomNumberGenerator, is_down: bool) -> void:
	_crumbs = crumbs
	_dice = dice
	_way = now.facing
	_ground = now.place.y
	lies = is_down
	_wound = (now.place + Quiller.MUZZLE + bow.line - body.chest).rotated(-body.lean)
	_wound_turn = bow.line.angle() - body.lean
	_bow = _let_go(probe, _ground - ARCH, bow.grip, bow.way, BOW_FLIES, -PI * 0.5)
	if bow.holds:
		var middle := bow.bolt - bow.bolt_way * QuillerBolts.LONG * 0.5
		_bolt = _let_go(probe, _ground - FLAT, middle, bow.bolt_way, BOLT_FLIES, 0.0 if bow.bolt_way.x > 0.0 else PI)
	bolts.floor_ends = _floor_ends(probe, now.place)
	var behind := now.place.x - bolts.floor_ends.x if _way > 0.0 else bolts.floor_ends.y - now.place.x
	_shift = maxf(LIES_ON - behind, 0.0) * _way
	if is_down:
		_wound = Vector2(3.0, 0.0)
		_wound_turn = -0.2
		_bow.lie_down()


func aim(weights: Weights, body: QuillerBody, delta: float) -> void:
	var goals := weights.goals
	for i in QuillerBody.PLACES:
		goals[i].x = goals[i].x * _way + _shift
	goals[Weight.TURN] = Vector2(_way, _way)
	goals[Weight.RAGS].x *= _way
	var under := Vector2(goals[Weight.CHEST].x, 0.0)
	_rock.step(0.0, delta)
	for i in 3:
		goals[i] = under + (goals[i] - under).rotated(_rock.value)
	# its hand goes to the bolt that hit it
	goals[Weight.HAND] = weights.at[Weight.CHEST] + _wound.rotated(body.lean)


## true in the tick it comes down
func step(weights: Weights, legs: LegSet, now: CreatureInput, since: float, delta: float) -> bool:
	var fell := lies
	if since == 0.0 and not lies:
		for i in 3:
			weights.rate[i] = THROWN[i]
		weights.rate[Weight.FACE].x = -14.0
	weights.fall(since, LATE, delta)
	var up := 5.0 * sin(PI * minf(since / HOP, 1.0)) if not lies else 0.0
	for i in 2:
		legs.drag(i, move_toward(legs.feet[i].position.x, now.place.x + FEET[i] * _way + _shift, 90.0 * delta), up, now.place)
	if not lies and since > 0.1 and weights.at[Weight.CHEST].y >= weights.goals[Weight.CHEST].y - 0.1:
		_land(weights, now)
	_bow.step(delta)
	if _bolt != null:
		_bolt.step(delta)
	return lies and not fell


func lay(body: QuillerBody, bow: QuillerBow, figure: CreatureFigure) -> void:
	bow.grip = _bow.place()
	bow.way = _bow.way()
	bow.bend = 0.0
	bow.lay()
	var out := Vector2.from_angle(_wound_turn + body.lean)
	var point := body.chest + _wound.rotated(body.lean) - out * DEEP
	figure.span(QuillerBody.Part.FATAL, point, point + out * QuillerBolts.LONG, QuillerBolts.LONG)
	if _bolt != null:
		bow.lay_bolt(_bolt.place() + _bolt.way() * QuillerBolts.LONG * 0.5, _bolt.way())


func _land(weights: Weights, now: CreatureInput) -> void:
	lies = true
	_rock.velocity = -3.4 * _way
	for i: int in [Weight.BOLTS, Weight.MORE_BOLTS]:
		weights.rate[i] += Vector2(_dice.randf_range(-7.0, 7.0), _dice.randf_range(-7.0, 7.0))
	for i in 8:
		_crumbs.drop(now.place + Vector2(_dice.randf_range(-14.0, 4.0) * _way, -1.0),
				Vector2(_dice.randf_range(-50.0, 50.0), _dice.randf_range(-60.0, -10.0)), 0.6, now.place.y)


## level is where it lies on this floor, it may come down on a lower one
func _let_go(probe: TerrainProbe, level: float, place: Vector2, way: Vector2, flies: Vector2, rests: float) -> QuillerLoose:
	var speed := flies * Vector2(_way, 1.0)
	var x := place.x + speed.x * FLIES_FOR
	var under := probe.cast(Vector2(x, level - 8.0), Vector2(x, level + DEPTH))
	return QuillerLoose.new(place, way, speed, rests, level + (under.point.y - _ground if under != null else DEPTH))


## how far the floor goes to both sides
func _floor_ends(probe: TerrainProbe, place: Vector2) -> Vector2:
	var ends := Vector2(place.x, place.x)
	for way: float in [-1.0, 1.0]:
		for i in range(2, LEDGE, 2):
			var x := place.x + i * way
			if probe.cast(Vector2(x, place.y - 4.0), Vector2(x, place.y + 4.0)) == null:
				break
			ends = Vector2(minf(ends.x, x), maxf(ends.y, x))
	return ends
