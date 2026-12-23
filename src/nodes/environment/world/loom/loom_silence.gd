class_name LoomSilence
extends Node2D
## The last cut goes through the warp: the clack stays out, the fields stay as they are, the small ones run. Where he then comes by here, a line goes tight.

@export var clock: WarpClock
@export var shears: Shears
@export var line: TautLine
@export var weavers: Array[SmallWeaver] = []

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	shears.shut.connect(_fall_silent)
	set_physics_process(false)


func reset() -> void:
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if (_player.global_position.x - global_position.x) * shears.facing >= 0.0:
		line.pull()
		set_physics_process(false)


func _fall_silent() -> void:
	if _player.is_dead or not clock.active:
		return
	clock.active = false
	for weaver in weavers:
		weaver.leave()
	set_physics_process(true)
