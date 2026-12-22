class_name NerveNet
extends Node2D
## walls white with nerves: a beat heard inside turns the hall over, the next turns it back

signal heard(at: Vector2)
signal struck

const TILE := 16.0

## in tiles, around the node
@export var size := Vector2i(20, 14)

var _heart: Heartbeat
var _player: Player:
	get:
		return GameManager.get_player()

@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	_heart = Heartbeat.of(self)
	_heart.beat.connect(_on_beat)
	add_to_group(LevelManager.RESETS)
	set_physics_process(false)


func reset() -> void:
	set_physics_process(false)


func _on_beat() -> void:
	var extent := Vector2(size) * TILE
	var spot := _player.global_position
	if Rect2(global_position - extent / 2.0, extent).has_point(spot):
		heard.emit(spot)
		set_physics_process(true)


func _physics_process(_delta: float) -> void:
	# the threads light first, the hall goes over with the muscles
	if _heart.age < Heartbeat.TENSE:
		return
	set_physics_process(false)
	if not _player.is_dead:
		struck.emit()
		_halls.turn_over()
