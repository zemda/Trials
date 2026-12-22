class_name HandOverHand
extends RefCounted

const APART := 4.5
## where a fist takes hold again climbing up and down, from the lower one's place at rest (px)
const HIGH := 8.0
const LOW := -10.0
## how far the other fist gets before that (px)
const TURN := 4.5

## px up the rope from the lower one's place at rest
var places := PackedFloat32Array([0.0, APART])
## the fist that moves on this tick, or -1
var moving := -1

var _wait := 0


func reset() -> void:
	places[0] = 0.0
	places[1] = APART
	moving = -1
	_wait = 0


func step(climbed: float) -> void:
	moving = -1
	_wait -= 1
	for i in 2:
		places[i] -= climbed
	var lower := 0 if places[0] < places[1] else 1
	if _wait > 0 or climbed == 0.0:
		return
	if climbed > 0.0 and places[1 - lower] < HIGH - TURN:
		_move(lower, HIGH, climbed)
	elif climbed < 0.0 and places[lower] > LOW + TURN:
		_move(1 - lower, LOW, climbed)


func _move(fist: int, to: float, climbed: float) -> void:
	moving = fist
	places[fist] = to + climbed * ArmPair.GRAB_TICKS
	_wait = ArmPair.GRAB_TICKS
