class_name DripSpot
extends Node2D

signal splashed(at: Vector2)

const WORLD_LAYER := 1

@export var drop_texture: Texture2D
@export var splash_texture: Texture2D
@export var splash_frames := 3
@export var min_wait := 1.2
@export var max_wait := 4.5
@export var gravity := 520.0
@export var splash_time := 0.18
## px down to where it splashes, 0 looks for the rock
@export var fall := 0.0

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _speed := 0.0
var _splash_left := 0.0
var _drop: Sprite2D
var _splash: Sprite2D


func _ready() -> void:
	_rng.seed = hash(Vector2i(position.round()))
	_wait = _rng.randf_range(0.0, max_wait)
	_drop = Sprite2D.new()
	_drop.texture = drop_texture
	_drop.visible = false
	add_child(_drop)
	_splash = Sprite2D.new()
	_splash.texture = splash_texture
	_splash.hframes = splash_frames
	_splash.offset.y = -splash_texture.get_height() * 0.5
	_splash.position.y = fall
	_splash.visible = false
	add_child(_splash)
	set_physics_process(fall <= 0.0)


func _physics_process(_delta: float) -> void:
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2.DOWN, global_position + Vector2.DOWN * 2000.0, WORLD_LAYER)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		fall = to_local(hit["position"]).y
		_splash.position.y = fall
	set_physics_process(false)


func _process(delta: float) -> void:
	if fall <= 0.0:
		return
	if _splash_left > 0.0:
		_splash_left -= delta
		_splash.frame = clampi(int((1.0 - _splash_left / splash_time) * splash_frames), 0, splash_frames - 1)
		_splash.visible = _splash_left > 0.0
	if _drop.visible:
		_speed += gravity * delta
		_drop.position.y += _speed * delta
		if _drop.position.y >= fall:
			_drop.visible = false
			_splash_left = splash_time
			_wait = _rng.randf_range(min_wait, max_wait)
			splashed.emit(_splash.global_position)
		return
	_wait -= delta
	if _wait <= 0.0:
		_drop.position.y = 2.0
		_speed = 0.0
		_drop.visible = true
