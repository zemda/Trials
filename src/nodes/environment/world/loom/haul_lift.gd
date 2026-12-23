@abstract class_name HaulLift
extends Hauler
## goes tight around whoever stands in it, takes him straight up and lets him go up there

signal went_tight
signal arrived

enum Phase { SLACK, TIGHT, LIFT, OVER }

## where he is let go
@export var top := -272.0
@export var tight_time := 0.26
@export var lift := 2300.0
@export var top_speed := 540.0

var _phase := Phase.SLACK
var _time := 0.0
var _speed := 0.0

@onready var _player: Player = GameManager.get_player()
@onready var _cue: SoundCue = $Cue
@onready var _winds: SoundLoop = $Winds


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	process_physics_priority = 20


func reset() -> void:
	_phase = Phase.SLACK
	_stop_winding()


func is_pulling() -> bool:
	return _phase in [Phase.TIGHT, Phase.LIFT]


func pull(delta: float) -> Vector2:
	_time += delta
	var at := to_local(_player.global_position)
	var aside := clampf(-at.x * 9.0, -120.0, 120.0)
	if _phase == Phase.TIGHT:
		if _time >= tight_time:
			_phase = Phase.LIFT
			_winds.turn(true)
		return Vector2(aside, -26.0)
	var left := at.y - top
	if left <= 1.0:
		_phase = Phase.OVER
		_cue.say_at(_player.global_position, &"flung")
		arrived.emit()
		return Vector2(0.0, -40.0)
	_speed = minf(_speed + lift * delta, minf(top_speed, sqrt(2.0 * lift * left) + 40.0))
	return Vector2(aside, -minf(_speed, left / delta))


func let_go() -> void:
	_stop_winding()
	if is_pulling():
		_phase = Phase.SLACK
	elif _phase == Phase.OVER:
		visible = false


func _take() -> void:
	_phase = Phase.TIGHT
	_time = 0.0
	_speed = 0.0
	haul(_player)
	_cue.say_at(_player.global_position, &"taut")
	went_tight.emit()


func _stands_in() -> bool:
	return _phase == Phase.SLACK and _player.is_on_floor() and can_haul(_player) and _is_around_him()


@abstract func _is_around_him() -> bool


# a level that is left has taken the loop along already
func _stop_winding() -> void:
	if _winds.is_inside_tree():
		_winds.turn(false)
