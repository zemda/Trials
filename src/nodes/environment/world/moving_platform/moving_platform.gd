class_name MovingPlatform
extends Path2D

## loop_speed is px per frame at 120 Hz
const LOOP_SPEED_REFERENCE_FPS := 120.0

@export_range(1, 100) var platform_length: int = 3
@export_range(0.1, 1000.0) var loop_speed: float = 0.2
@export_range(0.1, 1000.0) var not_loop_speed: float = 0.5: set = set_not_loop_speed
@export var loop: bool = false

var _player: Player = null

@onready var _path_follow: PathFollow2D = $PathFollow2D
@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	if not loop:
		_animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		_animation_player.play("move")
		_animation_player.speed_scale = not_loop_speed
		set_physics_process(false)

	_path_follow.loop = loop
	_path_follow.rotates = false
	TilePlatformBuilder.build($base, platform_length)
	MapKit.dress_fill($base)

	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(_restart)


func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(_restart):
		_player.player_death.disconnect(_restart)
	_player = null


func _physics_process(delta: float) -> void:
	_path_follow.progress += loop_speed * LOOP_SPEED_REFERENCE_FPS * delta


func set_not_loop_speed(value: float) -> void:
	not_loop_speed = value
	if _animation_player and _animation_player.is_playing():
		_animation_player.speed_scale = value


func get_progress() -> float:
	return _path_follow.progress


func _restart() -> void:
	_path_follow.progress = 0.0
	if not loop:
		_animation_player.seek(0.0, true)
	reset_physics_interpolation()
