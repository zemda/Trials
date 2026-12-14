class_name Tide
extends Node2D

signal started

enum State { IDLE, WAITING, RESETTING, DELAY, RISING }

## World y the player must rise above to start the tide.
@export var start_height: float = 0.0
@export var start_on_ready: bool = false
## Rise speed in px/s.
@export var speed: float = 40.0
## World y where the surface stops.
@export var stop_height: float = -100000.0
## Maximum distance the surface may trail below the player's feet, 0 disables. Never smaller than reset_gap.
@export var max_gap: float = 0.0
@export var catch_up_speed: float = 400.0
## Distance below the respawn point the surface drops to after a death.
@export var reset_gap: float = 220.0
@export var restart_delay: float = 1.0
@export var margin: float = 1200.0

@onready var _visual: ColorRect = $Visual

var _state := State.WAITING
var _surface := 0.0
var _origin_y := 0.0
var _speed := 0.0
var _timer := 0.0
var _pause_left := 0.0
var _player: Player
var _level: Node


func _ready() -> void:
	add_to_group("tide")
	_origin_y = global_position.y
	_surface = _origin_y
	_speed = speed
	_fit_visual()
	_apply_surface()
	visible = false
	_state = State.IDLE
	var parent := get_parent()
	if parent and not parent.is_node_ready():
		await parent.ready
	_level = parent
	_player = GameManager.get_player()
	if _player:
		_player.player_death.connect(_on_player_death)
	_state = State.WAITING
	if start_on_ready:
		start()


func surface_y() -> float:
	return _surface


func is_running() -> bool:
	return _state == State.RISING or _state == State.DELAY


func start() -> void:
	if is_running():
		return
	_state = State.RISING
	_speed = speed
	_pause_left = 0.0
	visible = true
	_apply_surface(true)
	started.emit()


func stop() -> void:
	_state = State.IDLE
	_surface = _origin_y
	visible = false
	_apply_surface(true)


func set_speed(value: float) -> void:
	_speed = value


func pause_for(seconds: float) -> void:
	_pause_left = maxf(_pause_left, seconds)


func _physics_process(delta: float) -> void:
	if _player == null or _state == State.IDLE or _player.is_dead or _level_busy():
		return
	var feet := _player.global_position.y
	match _state:
		State.WAITING:
			if feet < start_height:
				start()
		State.RESETTING:
			_finish_reset(feet)
		State.DELAY:
			_surface = maxf(_surface, feet + reset_gap)
			_timer -= delta
			if _timer <= 0.0:
				_state = State.RISING
			_apply_surface()
		State.RISING:
			_rise(delta, feet)
			if feet >= _surface:
				_state = State.RESETTING
				_player.die()


func _rise(delta: float, feet: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
	elif _surface > stop_height:
		var step := _speed * delta
		if max_gap > 0.0:
			var excess := _surface - (feet + maxf(max_gap, reset_gap))
			step = maxf(step, minf(excess, catch_up_speed * delta))
		_surface = maxf(_surface - step, stop_height)
	_apply_surface()


func _finish_reset(feet: float) -> void:
	if not start_on_ready and feet >= start_height:
		_state = State.WAITING
		_surface = _origin_y
		visible = false
		_apply_surface(true)
		return
	_surface = maxf(maxf(_respawn_y(), feet) + reset_gap, stop_height)
	_timer = restart_delay
	_state = State.DELAY
	visible = true
	_apply_surface(true)


func _respawn_y() -> float:
	var checkpoint = _level.get("_current_checkpoint")
	if checkpoint != null:
		var node := _level.get_node_or_null(checkpoint) as Node2D
		if node:
			return node.global_position.y
	var start_point = _level.get("player_start_point")
	return start_point.global_position.y if start_point else _player.global_position.y


func _level_busy() -> bool:
	return _level != null and _level.get("_is_recreating_nodes") == true


func _on_player_death() -> void:
	_state = State.RESETTING if _state != State.IDLE else State.IDLE
	_speed = speed
	_pause_left = 0.0


func _apply_surface(teleport: bool = false) -> void:
	global_position.y = _surface
	if teleport:
		reset_physics_interpolation()


func _fit_visual() -> void:
	var level := get_parent()
	var left: float = level.get("camera_limit_left") if level and level.get("camera_limit_left") != null else 0.0
	var right: float = level.get("camera_limit_right") if level and level.get("camera_limit_right") != null else 10000.0
	left -= margin
	right += margin
	_visual.position = Vector2(left - global_position.x, -90.0)
	_visual.size = Vector2(right - left, 9000.0)
