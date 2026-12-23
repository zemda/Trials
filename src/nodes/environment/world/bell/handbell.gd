class_name Handbell
extends Node2D

signal rang(at: Vector2)

const ABILITY := &"handbell"

@export var pause := 1.5
@export_range(64.0, 1600.0, 16.0) var reach := 400.0
## rings only once somebody has handed it to him
@export var given := false

var _rest := 0.0
var _has_it: Player

@onready var _wave: BellWave = $Wave


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	AbilityInputs.register()


func reset() -> void:
	_rest = 0.0


func _physics_process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	var player := GameManager.get_player()
	if not given and player != null and player != _has_it:
		_has_it = player
		player.abilities.lend(AbilityCatalog.flag(ABILITY), true)
	if _rest > 0.0 or player == null or player.is_dead or not Input.is_action_just_pressed(ABILITY):
		return
	if given and not player.abilities.has(ABILITY):
		return
	_rest = pause
	_wave.global_position = player.global_position
	_wave.ring(reach, false)
	rang.emit(player.global_position)
