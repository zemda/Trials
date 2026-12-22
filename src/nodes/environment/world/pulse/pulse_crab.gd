class_name PulseCrab
extends Node2D

signal startled

const GRAVITY := 980.0
const WORLD := 1
const REACH := 900.0
const PACE := 0.55
const STEP := 3.0
const STEPS := 4
const CLAWS_UP := 4
const FALLING := 5
const STARTLED := 0.6

## px to both sides
@export var span := 30.0
## px/s up on every beat, for one that sits on what throws
@export var tossed := 0.0
## the floor ring it sits on, it holds fast when that opens
@export var ring: MuscleRing

var _home := 0.0
var _clock := 0.0
var _speed := 0.0
var _stands := 0.0
var _ground := 0.0
var _falls := false
var _heart: Heartbeat

@onready var _picture: Sprite2D = $Picture


func _ready() -> void:
	_heart = Heartbeat.of(self)
	_home = global_position.x
	_clock = _home * 0.13
	_ground = global_position.y
	if tossed > 0.0:
		_heart.beat.connect(_on_tossed)


func _physics_process(delta: float) -> void:
	if _falls:
		_speed += GRAVITY * delta
		global_position.y = minf(global_position.y + _speed * delta, _ground)
		_falls = global_position.y < _ground
	elif _heart.age < STARTLED:
		if _picture.frame != CLAWS_UP:
			startled.emit()
		_picture.frame = CLAWS_UP
		if ring != null:
			global_position.x = ring.global_position.x + ring.carried(_home - ring.global_position.x + _stands)
	else:
		_clock += delta
		var place := span * clampf(1.6 * sin(_clock * PACE), -1.0, 1.0)
		_stands = place
		global_position.x = _home + place
		if ring != null:
			global_position.x = ring.global_position.x + ring.carried(global_position.x - ring.global_position.x)
		_picture.frame = int(absf(place) / STEP) % STEPS


func _on_tossed() -> void:
	_speed = -tossed
	_falls = true
	_picture.frame = FALLING


func _on_crossed(_map: Transform2D) -> void:
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2.DOWN, global_position + Vector2.DOWN * REACH, WORLD)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	_ground = global_position.y if hit.is_empty() else (hit["position"] as Vector2).y
	_speed = 0.0
	_falls = true
	_picture.frame = FALLING
