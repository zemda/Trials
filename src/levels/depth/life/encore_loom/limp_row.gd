class_name LimpRow
extends Node2D
## They hang from their strings and sway, all of them wider while a thread runs through the room.

## degrees
@export var sway := 0.7
@export var stirred := 4.5
@export var stirs_in := 0.9
@export var calms_in := 5.0

var _stir := 0.0
var _clock := 0.0
var _threads: Array[HeelThread] = []
var _dolls: Array[Node2D] = []


func _ready() -> void:
	_threads.assign(RoomThings.find(self, "HeelThread"))
	_dolls.assign(get_children())


func _process(delta: float) -> void:
	_stir = move_toward(_stir, 1.0, delta / stirs_in) if RoomThings.is_one_out(_threads) else move_toward(_stir, 0.0, delta / calms_in)
	_clock += delta
	var wide := deg_to_rad(lerpf(sway, stirred, smoothstep(0.0, 1.0, _stir)))
	for i in _dolls.size():
		_dolls[i].rotation = wide * sin(_clock * (1.5 + 0.5 * fmod(i * 0.618, 1.0)) + i * 2.4)
