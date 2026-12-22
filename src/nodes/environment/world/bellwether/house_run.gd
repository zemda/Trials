class_name HouseRun
extends Node

const NEAR := 16.0

@export var house: WalkingHouse
## he has to stand on this one
@export var rider_on: WalkingHouse
@export var after := 0.5
## x it runs to
@export var to := 0.0
## where it changes the row by itself, x of its middle
@export var changes := PackedFloat32Array()

var _stood := 0.0
var _runs := false
var _next := 0


func _init() -> void:
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func reset() -> void:
	_stood = 0.0
	_runs = false
	_next = 0


func _physics_process(delta: float) -> void:
	if _runs:
		if _next < changes.size() and house.at.x > changes[_next] and house.cross():
			_next += 1
		# he got off before it was over
		if WalkingHouse.mount() == null and house.at.x < to - NEAR:
			house.run_home()
			reset()
		return
	_stood = _stood + delta if WalkingHouse.mount() == rider_on else 0.0
	if _stood >= after:
		_runs = true
		house.bolt(to)
