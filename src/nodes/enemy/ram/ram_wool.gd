class_name RamWool
extends RefCounted
## the wool of its back stands up, gives way under him and passes on every blow

const Weight := RamBody.Weight
## so far over what carries him, and more when the body rises over RISES. it gives way under him by no more than MOST
const STANDS: PackedFloat32Array = [1.2, 1.9, 1.0, 1.7, 1.1, 1.6]
const RISES := -22.5
const MOST := 2.0
## half of him and half of a lock
const PRESSES := 9.0
## how much of a blow is left a pixel further
const FADES := 0.08

var _weights: Weights
var _crumbs: Crumbs
var _dice: RandomNumberGenerator


func _init(weights: Weights, crumbs: Crumbs, dice: RandomNumberGenerator) -> void:
	_weights = weights
	_crumbs = crumbs
	_dice = dice


func comb(goals: PackedVector2Array, now: CreatureInput) -> void:
	for i in 3:
		goals[Weight.WOOL + i] = Vector2(_stands(2 * i, now), _stands(2 * i + 1, now))


func ruffle(hard: float, from: float) -> void:
	for i in STANDS.size():
		var strong := hard * exp(-FADES * absf(RamBody.LOCKS[i] - from))
		_weights.rate[Weight.WOOL + (i >> 1)] += Vector2(0.0, strong) if i & 1 else Vector2(strong, 0.0)


## he comes down there: it goes down under him and jumps up beside him
func press(hard: float, from: float) -> void:
	ruffle(hard, from)
	for i in STANDS.size():
		if absf(RamBody.LOCKS[i] - from) < PRESSES:
			_weights.rate[Weight.WOOL + (i >> 1)][i & 1] = -hard


func dust(count: int, hard: float, speed: float, now: CreatureInput) -> void:
	for i in count:
		var x := _dice.randf_range(-17.0, 17.0)
		_crumbs.drop(now.place + Vector2(x, -Ram.BACK_HEIGHT + _dice.randf_range(-2.0, 4.0)),
				Vector2(signf(x) * _dice.randf_range(0.2, 1.0) * hard + speed * 0.2, _dice.randf_range(-0.8, 0.1) * hard),
				_dice.randf_range(0.5, 0.9), now.place.y, 0.25)


func _stands(lock: int, now: CreatureInput) -> float:
	var x := RamBody.LOCKS[lock]
	if now.ridden:
		return 0.0 if absf(x - now.look.x) < PRESSES else STANDS[lock]
	var fore := x * now.facing / 25.0 + 0.5
	var body := lerpf(_weights.at[Weight.RUMP].y, _weights.at[Weight.WITHERS].y, fore)
	return minf(STANDS[lock] + maxf((RISES - body) * 0.5, 0.0), MOST)
