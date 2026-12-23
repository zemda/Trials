class_name SpitterStrike
extends RefCounted

const Weight := SpitterBody.Weight
const FROM := 0.8
const FIRES := 0.56
const START := Vector2(0.0, -7.0)
const GRAVITY := 2000.0
const TICK := 1.0 / 60.0
const KEEPS := 18.0
const CLEAR := 13.0
const LATEST := 0.15
const BREAST := Vector2(-5.5, -17.2)
const MOUTH := 7.5
const HOOK := 12.0
const DEEPER := 0.8
const DIPS := 0.8
const BENDS := 12.5
const HASTE := 1.35
const GAPE := 0.72
const MOUTHS := Vector2(0.56, 0.75)
const KICK := Vector2(-70.0, 30.0)
const BELLY_KICK := Vector2(90.0, -120.0)
const GUT_KICK := -5.0

var _side := 1.0
var _launch := Vector2.ZERO
var _leaves := 0.0
var _from := Vector2.ZERO
var _looks := Vector2.ZERO
var _fired := Vector2.ZERO
var _gone := -1.0


static func leaves(launch: Vector2) -> float:
	var ahead := Vector2(absf(launch.x), launch.y)
	var flown := TICK
	while flown < LATEST and (_way(ahead, flown).length() < KEEPS or _skull(ahead, flown).distance_to(BREAST) < CLEAR):
		flown += TICK
	return flown


func begin(launch: Vector2, neck: Vector2, look: float, side: float) -> void:
	_side = side
	_launch = Vector2(launch.x * side, launch.y)
	_leaves = leaves(_launch)
	_from = _round(neck)
	_looks = Vector2(look, _speed(_launch, _leaves).angle())
	_gone = -1.0


## the shot starts to move a tick after it was fired
func fly(seat: Vector2, delta: float) -> bool:
	if _gone < 0.0:
		_fired = seat
		_gone = 0.0
		return true
	if _gone > _leaves - TICK * 0.5:
		return false
	_gone += delta
	return true


func share(warned: float) -> float:
	return FIRES * inverse_lerp(FROM, 1.0, warned) if _gone < 0.0 else lerpf(FIRES, 1.0, minf(_gone / _leaves, 1.0))


func mouthful(warned: float) -> float:
	return smoothstep(MOUTHS.x, MOUTHS.y, share(warned))


func kick(weights: Weights) -> void:
	weights.rate[Weight.BODY] += KICK * Vector2(_side, 1.0)
	weights.rate[Weight.BELLY] += BELLY_KICK * Vector2(_side, 1.0)
	weights.rate[Weight.GUT].y += GUT_KICK


func lead(neck: SpitterNeck, chest: Vector2, seat: Vector2, weights: Weights, warned: float, delta: float) -> void:
	var was := weights.at[Weight.HEAD]
	var whipped := share(warned)
	var u := pow(whipped, HASTE)
	var to := _round((seat if _gone < 0.0 else _fired) + _skull(_launch, _leaves) * Vector2(_side, 1.0) - chest)
	var over := Vector2(to.x + DEEPER * cos(to.x), BENDS)
	var at := _from.lerp(over, u).lerp(over.lerp(to, u), u)
	neck.follow(chest, seat, weights, chest + Vector2.from_angle(at.x) * Vector2(at.y * _side, at.y), smoothstep(0.0, 0.4, whipped), SpitterNeck.BOWED, _side)
	for i in SpitterNeck.LINKS:
		weights.rate[Weight.LOW + i] = (weights.at[Weight.HEAD] - was) * ((i + 1.0) / SpitterNeck.LINKS / delta)
	weights.at[Weight.FACE] = Vector2(lerpf(lerpf(_looks.x, DIPS, u), lerpf(DIPS, _looks.y, u), u), GAPE * smoothstep(0.3, 0.7, whipped))
	weights.rate[Weight.FACE] = Vector2.ZERO


static func _way(launch: Vector2, flown: float) -> Vector2:
	return launch * flown + Vector2(0.0, GRAVITY * flown * (flown + TICK) * 0.5)


static func _speed(launch: Vector2, flown: float) -> Vector2:
	return launch + Vector2(0.0, GRAVITY * flown)


static func _skull(launch: Vector2, flown: float) -> Vector2:
	return START + _way(launch, flown) - Vector2(MOUTH, 1.0).rotated(_speed(launch, flown).angle())


func _round(way: Vector2) -> Vector2:
	return Vector2(wrapf(atan2(way.y, way.x * _side), -1.5 * PI, 0.5 * PI), way.length())
