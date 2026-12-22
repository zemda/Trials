class_name Whims
extends RefCounted
## small things a body does for no reason, each after a while of its own

var _dice: RandomNumberGenerator
## for each the least and the most seconds in between
var _pauses: PackedVector2Array
var _left := PackedFloat32Array()


func _init(dice: RandomNumberGenerator, pauses: PackedVector2Array) -> void:
	_dice = dice
	_pauses = pauses
	for pause in pauses:
		_left.append(dice.randf_range(0.3, pause.y))


func again(which: int, after: float) -> void:
	_left[which] = after


func due(which: int, delta: float) -> bool:
	_left[which] -= delta
	if _left[which] > 0.0:
		return false
	_left[which] = _dice.randf_range(_pauses[which].x, _pauses[which].y)
	return true
