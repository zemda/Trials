class_name Cue
extends Node

signal fired

## his x is beyond it
@export var past: Node2D
@export var stands_on: WalkingHouse
@export var struck: Bell
@export var after := 0.0

var _struck := false
var _met := false
var _waited := 0.0


func _init() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	if struck != null:
		struck.struck.connect(func() -> void: _struck = true)


func reset() -> void:
	_struck = false
	_met = false
	_waited = 0.0
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_met = _met or _holds()
	if not _met:
		return
	_waited += delta
	if _waited >= after:
		set_physics_process(false)
		fired.emit()


func _holds() -> bool:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return false
	return (past == null or player.global_position.x >= past.global_position.x) \
			and (stands_on == null or WalkingHouse.mount() == stands_on) \
			and (struck == null or _struck)
