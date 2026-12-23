class_name WispStroke
extends RefCounted

const CLOSES := 0.17
const APART := 0.08
const TAKES := 0.44
const STRONG := Vector2(0.7, 1.2)

var closed := 0.0
var thrown := 0.0

var _dice: RandomNumberGenerator
var _closes := 0.0
var _share := 0.0
var _strong := 1.0


func _init(dice: RandomNumberGenerator) -> void:
	_dice = dice
	_closes = CLOSES + dice.randf_range(-APART, APART)


func hover(progress: float) -> void:
	_go(fposmod(progress - _closes, 1.0))


func swim(delta: float) -> void:
	_go(fposmod(_share + delta / TAKES, 1.0))


func rest() -> void:
	_go(0.0)


func _go(share: float) -> void:
	if share < _share:
		_strong = _dice.randf_range(STRONG.x, STRONG.y)
	_share = share
	closed = (smoothstep(0.0, 0.12, share) - smoothstep(0.2, 0.7, share)) * _strong
	thrown = (smoothstep(0.02, 0.26, share) - smoothstep(0.3, 1.0, share)) * _strong
