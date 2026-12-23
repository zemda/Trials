class_name Tide
extends Node2D

signal started

const GROUP := &"tide"

@export var start_height: float = 0.0
@export var start_on_ready: bool = false
@export var speed: float = 40.0
@export var stop_height: float = -100000.0
@export var max_gap: float = 0.0
@export var catch_up_speed: float = 400.0
@export var reset_gap: float = 220.0
@export var restart_delay: float = 1.0
@export var margin: float = 1200.0

var current_speed := 0.0
var pause_left := 0.0

var _surface := 0.0
var _origin_y := 0.0
var _player: Player
var _level := TideLevel.new(null)

@onready var fsm: TrapFSM = $FSM
@onready var visual: TideVisual = $Look
@onready var _rect: ColorRect = $Visual


func _ready() -> void:
	add_to_group(GROUP)
	var material := _rect.material.duplicate() as ShaderMaterial
	_rect.material = material
	_dress(material)
	visual.setup(material)
	_origin_y = global_position.y
	_surface = _origin_y
	current_speed = speed
	var parent := get_parent()
	_level = TideLevel.new(parent)
	visual.fit(_rect, _level.span(), margin)
	fsm.host = self
	if parent and not parent.is_node_ready():
		await parent.ready
	if not is_inside_tree():
		return
	TideMask.bake(parent, material)
	_player = GameManager.get_player()
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	fsm.change_state_to(fsm.states.WAITING)
	if start_on_ready:
		start()


func _dress(material: ShaderMaterial) -> void:
	var kit := MapKit.of(self)
	if kit == null:
		return
	material.set_shader_parameter(&"crest_color", kit.edge_color())
	material.set_shader_parameter(&"depth_tex", kit.textures.get(&"tide_depth", material.get_shader_parameter(&"depth_tex")))
	for part in kit.tide:
		material.set_shader_parameter(part, kit.tide[part])


func surface_y() -> float:
	return _surface


func feet() -> float:
	return _player.global_position.y


func is_running() -> bool:
	return (fsm.current_state as TideState).runs()


func is_rising() -> bool:
	return fsm.current_state == fsm.state_list[fsm.states.RISING]


func is_held() -> bool:
	return fsm.current_state == fsm.state_list[fsm.states.DELAY] or pause_left > 0.0 or _surface <= stop_height


func gap_to_player() -> float:
	if _player and not _player.is_dead and is_rising():
		return _surface - _player.global_position.y
	return INF


func start() -> void:
	if is_running():
		return
	current_speed = speed
	pause_left = 0.0
	visible = true
	_apply_surface(true)
	fsm.change_state_to(fsm.states.RISING)
	started.emit()


func stop() -> void:
	fsm.change_state_to(fsm.states.IDLE)


func set_speed(value: float) -> void:
	current_speed = value


func pause_for(seconds: float) -> void:
	pause_left = maxf(pause_left, seconds)


func rest() -> void:
	_surface = _origin_y
	visible = false
	_apply_surface(true)


func begin_delay() -> void:
	_surface = maxf(maxf(_level.respawn_y(_player.global_position.y), feet()) + reset_gap, stop_height)
	visible = true
	_apply_surface(true)


func keep_clear_of_feet() -> void:
	_surface = maxf(_surface, feet() + reset_gap)
	_apply_surface()


func rise(delta: float, player_feet: float) -> void:
	if pause_left > 0.0:
		pause_left -= delta
	elif _surface > stop_height:
		var step := current_speed * delta
		if max_gap > 0.0:
			var excess := _surface - (player_feet + maxf(max_gap, reset_gap))
			step = maxf(step, minf(excess, catch_up_speed * delta))
		_surface = maxf(_surface - step, stop_height)
	_apply_surface()


func catch() -> void:
	fsm.change_state_to(fsm.states.RESETTING)
	visual.show_catch(Vector2(_player.global_position.x, _surface))
	_player.die()


func _physics_process(delta: float) -> void:
	if _player == null or is_idle() or _level.busy():
		return
	fsm.tick(delta)


func is_idle() -> bool:
	return fsm.current_state == fsm.state_list[fsm.states.IDLE]


func reset() -> void:
	if not is_idle():
		fsm.change_state_to(fsm.states.RESETTING)
	current_speed = speed
	pause_left = 0.0


func _apply_surface(teleport: bool = false) -> void:
	global_position.y = _surface
	if teleport:
		reset_physics_interpolation()
