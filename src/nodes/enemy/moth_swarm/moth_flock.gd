class_name MothFlock
extends RefCounted
## which of the moths does what. what all of them want they do one after the other

enum Wants { REST, HIM, LIGHT }
enum Does { DANCES, FILLS, GATHERS, STREAMS, SURROUNDS, LANDS, SITS }
enum Whim { SITS_DOWN, HOPS }

## the first ones are the mass that kills, clumps that fill it and round them single ones. the others are its tail
const FILLING := 16
const DENSE := 38
## from this one on the mass never sits down, so he always sees where it is
const GUARDS := 26
const PAUSES: PackedVector2Array = [Vector2(0.03, 0.12), Vector2(0.8, 2.6)]
## how far from home the mass sits, how far the others, and how far from each other (px)
const SEATS := Vector2(52.0, 92.0)
const APART := 4.5
## seconds a wing is open before its moth is gone
const OPENS := 0.1
## for each of Does how often a second something throws one off its way, and how hard (px/s)
const KICKS: PackedVector2Array = [Vector2(2.6, 40.0), Vector2(0.4, 30.0), Vector2(1.2, 45.0), Vector2(1.5, 35.0), Vector2(2.5, 40.0), Vector2.ZERO, Vector2.ZERO]

var swarm: Swarm
## up from what each sits on, twice as long when its wings are open
var up := PackedVector2Array()
## somebody sat down or left since the picture was told
var is_reseated := true

var _dice: RandomNumberGenerator
var _crumbs: Crumbs
var _whims: Whims
var _wants := Wants.REST
var _does := PackedByteArray()
var _who: Array[PackedInt32Array] = []
## seconds until each does what all want, below zero it does
var _waits := PackedFloat32Array()
var _longest := 0.0
var _normals := PackedVector2Array()


func _init(moths: Swarm, dice: RandomNumberGenerator, crumbs: Crumbs) -> void:
	swarm = moths
	_dice = dice
	_crumbs = crumbs
	_whims = Whims.new(dice, PAUSES)
	_does.resize(swarm.size())
	_waits.resize(swarm.size())
	_normals.resize(swarm.size())
	up.resize(swarm.size())


func who(does: Does) -> PackedInt32Array:
	return _who[does]


## as if they always had done it
func begin(wants: Wants, home: Vector2, probe: TerrainProbe) -> void:
	_wants = wants
	_longest = -1.0
	_waits.fill(-1.0)
	up.fill(Vector2.ZERO)
	is_reseated = true
	_who.clear()
	for does in Does.size():
		_who.append(PackedInt32Array())
	for i in swarm.size():
		_does[i] = _wanted_of(i)
		_who[_does[i]].append(i)
	for i in swarm.size() * 3 if wants == Wants.REST else 0:
		_look_for_a_seat(i % swarm.size(), home, probe)


## from the one that is nearest to a place on
func startle(wants: Wants, from: Vector2, takes: float) -> void:
	_wants = wants
	_longest = takes
	var least := INF
	var most := 0.0
	for i in swarm.size():
		_waits[i] = swarm.at[i].distance_to(from)
		least = minf(least, _waits[i])
		most = maxf(most, _waits[i])
	for i in swarm.size():
		_waits[i] = takes * (_waits[i] - least) / maxf(most - least, 1.0)


func fall_apart(after: float, takes: float) -> void:
	_wants = Wants.REST
	_longest = after + takes
	for i in swarm.size():
		_waits[i] = after + swarm.own[i] * takes


func step(delta: float) -> void:
	if _longest >= 0.0:
		_longest -= delta
		_call_next(delta)
	for does in Does.size():
		_kick(_who[does], KICKS[does].x * delta, KICKS[does].y)


## at home one after the other finds itself a seat, and leaves it again for no reason
func rest(home: Vector2, probe: TerrainProbe, delta: float) -> void:
	if _whims.due(Whim.SITS_DOWN, delta) and not _who[Does.DANCES].is_empty():
		_look_for_a_seat(_any(_who[Does.DANCES]), home, probe)
	if _whims.due(Whim.HOPS, delta) and not _who[Does.SITS].is_empty():
		_take_off(_any(_who[Does.SITS]))


## so many leave the tail for him, or come back to it
func send_round(most: int) -> void:
	if _who[Does.SURROUNDS].size() < most and not _who[Does.STREAMS].is_empty():
		_give(_who[Does.STREAMS][-1], Does.SURROUNDS)
	elif _who[Does.SURROUNDS].size() > most:
		_give(_who[Does.SURROUNDS][-1], Does.STREAMS)


func seat_the_landed() -> void:
	for i in _who[Does.LANDS].duplicate():
		if swarm.at[i].distance_squared_to(swarm.goals[i]) < 2.0:
			swarm.at[i] = swarm.goals[i]
			swarm.rate[i] = Vector2.ZERO
			up[i] = _normals[i]
			is_reseated = true
			_give(i, Does.SITS)


func _wanted_of(which: int) -> Does:
	if _wants == Wants.REST:
		return Does.DANCES
	if which < DENSE:
		return Does.FILLS if which < FILLING else Does.GATHERS
	return Does.SURROUNDS if _wants == Wants.LIGHT else Does.STREAMS


func _call_next(delta: float) -> void:
	for i in _waits.size():
		if _waits[i] < 0.0:
			continue
		_waits[i] -= delta
		var is_seated := _does[i] == Does.SITS
		if is_seated and _wants == Wants.REST:
			continue
		if _waits[i] >= 0.0:
			if is_seated and _waits[i] < OPENS:
				up[i] = _normals[i] * 2.0
				is_reseated = true
			continue
		if is_seated:
			_take_off(i)
		_give(i, _wanted_of(i))


func _look_for_a_seat(which: int, home: Vector2, probe: TerrainProbe) -> void:
	if _does[which] != Does.DANCES or (which >= GUARDS and which < DENSE):
		return
	var found := probe.cast(home, home + Vector2.from_angle(_dice.randf() * TAU) * (SEATS.x if which < DENSE else SEATS.y))
	if found == null or found.carrier is not TileMapLayer:
		return
	for does: Does in [Does.LANDS, Does.SITS]:
		for other in _who[does]:
			if swarm.goals[other].distance_squared_to(found.point) < APART * APART:
				return
	swarm.goals[which] = found.point
	_normals[which] = found.normal
	_give(which, Does.LANDS)


func _take_off(which: int) -> void:
	var away := _normals[which]
	var along := away.orthogonal()
	swarm.rate[which] = away * _dice.randf_range(70.0, 130.0) + along * _dice.randf_range(-50.0, 50.0)
	up[which] = Vector2.ZERO
	is_reseated = true
	_give(which, Does.DANCES)
	if which % 2 == 0:
		_crumbs.drop(swarm.at[which] + away * 2.0, away * _dice.randf_range(5.0, 30.0) + along * _dice.randf_range(-20.0, 20.0), _dice.randf_range(0.4, 0.9), INF, 0.1)


func _give(which: int, does: Does) -> void:
	var before := _who[_does[which]]
	before.remove_at(before.find(which))
	_who[does].append(which)
	_does[which] = does


func _any(some: PackedInt32Array) -> int:
	return some[_dice.randi_range(0, some.size() - 1)]


func _kick(some: PackedInt32Array, often: float, hard: float) -> void:
	if some.is_empty() or often == 0.0:
		return
	for n in int(some.size() * often + _dice.randf()):
		swarm.rate[_any(some)] += Vector2(_dice.randf_range(-0.8, 0.8), _dice.randf_range(-1.2, 0.5)) * hard
