class_name RamFall
extends RefCounted
## it dies by its own weight: the chest gives way, the rump comes after it, the horns rock until they lie

const Weight := RamBody.Weight
## how fast a last jolt throws up chest, rump and head (px/s)
const JOLT: PackedFloat32Array = [-25.0, 0.0, -110.0]
## the falling chest tips up the rump (px/s) and so many seconds later that gives way too, when they stand LONG apart
const TIPS := Vector2(16.0, -14.0)
const COMES_AFTER := 0.24
const LONG := 18.5
## what is left of its height when it lies
const SAGS := 0.8
## what comes down faster than this is heard to
const THUD := 60.0

## its chest is down
var lies := false

var _weights: Weights
var _body: RamBody
var _wool: RamWool
var _crumbs: Crumbs
var _dice: RandomNumberGenerator
var _roll := RigSpring.new(2.3, 0.16)
var _apart := 1.0
## seconds until chest, rump and head give way
var _gives := PackedFloat32Array([0.0, COMES_AFTER, 0.0])


func _init(weights: Weights, body: RamBody, wool: RamWool, crumbs: Crumbs, dice: RandomNumberGenerator) -> void:
	_weights = weights
	_body = body
	_wool = wool
	_crumbs = crumbs
	_dice = dice


## it shows up alive, or it lay there before
func rest(dead: bool) -> void:
	lies = dead
	_roll.snap(0.0)
	_body.flat = SAGS if dead else 1.0
	_body.roll = 0.0


func begin() -> void:
	_apart = minf(absf(_weights.at[Weight.WITHERS].x - _weights.at[Weight.RUMP].x) / LONG, 1.0)
	_gives[Weight.RUMP] = COMES_AFTER * _apart
	_weights.loose = JOLT.size()
	for i in JOLT.size():
		_weights.rate[i].y = JOLT[i]


## room is how far its head can go
func step(now: CreatureInput, since: float, room: float, delta: float) -> void:
	var rate := _weights.rate
	var was := Vector3(rate[0].y, rate[1].y, rate[2].y)
	_weights.fall(since, _gives, delta)
	if since < _gives[Weight.RUMP]:
		_weights.at[Weight.RUMP] += Vector2(TIPS.x * now.facing, TIPS.y) * _apart * delta
	if lies:
		_body.flat = move_toward(_body.flat, SAGS, 0.9 * delta)
	_weights.keep(Weight.HEAD, now.facing, room, -6.0)
	for i in 3:
		if was[i] > THUD and rate[i].y <= 0.0:
			_thud(i, was[i], now)
	_roll.step(0.0, delta)
	_body.roll = _roll.value


func _thud(which: int, fast: float, now: CreatureInput) -> void:
	if which == Weight.HEAD:
		_roll.velocity += fast * 0.028 * now.facing
		_weights.rate[Weight.FACE].y += 4.0
	elif which == Weight.RUMP:
		_weights.rate[Weight.HAIR].y -= 9.0
	else:
		lies = true
	var x := _weights.at[which].x
	_wool.ruffle(fast * 0.3, x)
	for i in 5:
		_crumbs.drop(now.place + Vector2(x + _dice.randf_range(-7.0, 7.0), -1.0),
				Vector2(_dice.randf_range(-60.0, 60.0), _dice.randf_range(-45.0, -10.0)), 0.6, now.place.y, 0.3)
