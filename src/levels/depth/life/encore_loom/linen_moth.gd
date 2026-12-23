class_name LinenMoth
extends Node2D
## Sits on the linen and is drawn open for as long as a thread runs through its room.

## right, left and their shadows in the same order
@export var fore: Array[Node2D] = []
@export var hind: Array[Node2D] = []
## they draw it open from above
@export var hands: Array[Node2D] = []
@export_range(0.0, 90.0) var fore_folded := 56.0
@export_range(0.0, 90.0) var hind_folded := 34.0
## px the hands rise
@export var lift := 70.0
@export var opens_in := 1.4
@export var folds_in := 3.6

var _open := 0.0
var _clock := 0.0
var _threads: Array[HeelThread] = []


func _ready() -> void:
	_threads.assign(RoomThings.find(self, "HeelThread"))
	for hand in hands:
		hand.position.y += lift


func _process(delta: float) -> void:
	var before := smoothstep(0.0, 1.0, _open)
	_open = move_toward(_open, 1.0, delta / opens_in) if RoomThings.is_one_out(_threads) else move_toward(_open, 0.0, delta / folds_in)
	_clock += delta
	var drawn := smoothstep(0.0, 1.0, _open)
	var stir := 0.011 * sin(_clock * 1.3) + 0.05 * _open * (1.0 - _open) * sin(_clock * 41.0)
	for i in fore.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		fore[i].rotation = side * (deg_to_rad(fore_folded) * (1.0 - drawn) + stir)
		hind[i].rotation = side * (deg_to_rad(hind_folded) * (1.0 - smoothstep(0.2, 1.0, _open)) - stir * 0.6)
	for hand in hands:
		hand.position.y -= (drawn - before) * lift
