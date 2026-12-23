class_name Toll
extends Node2D

signal struck(force: float)

## px its light runs, has to get past everybody
@export var reach := 3200.0
## x from, to of the houses it calls and wakes, all when zero
@export var calls := Vector2.ZERO
## how near the chapel is by now
@export_range(0.0, 1.0, 0.05) var nearness := 0.85
## seconds, once when 0
@export var every := 0.0

var _next := 0.0

@onready var _wave: BellWave = $Wave


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	reset()


func reset() -> void:
	set_physics_process(false)


func strike() -> void:
	_wave.ring(reach, false, null, calls)
	_next = every
	struck.emit(nearness)
	set_physics_process(every > 0.0)


func _physics_process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		strike()
