class_name GalleryPainter
extends Node2D
## He paints his sky and knows that somebody is there. He looks at who comes to stand near him, and shakes his brush at who waits for the pot.

const GRAVITY := 420.0

@export var pot: PaintPot
@export var head: Node2D
@export var brush: Node2D
@export var paints: AnimationPlayer
@export var thrown: CPUParticles2D
@export var lands: CPUParticles2D
@export var patter: AudioStreamPlayer2D
## px
@export var hears := 120.0
## s he looks up
@export var looks := 1.4
@export var tilt := 0.22
## s before he shakes the brush, and until he does it again
@export var patience := 0.8
@export var again := 3.0
## s
@export var shakes := 0.9
@export var swing := 0.55
## px/s the drops fly up first
@export var toss := 90.0
## px beside him
@export var misses := 18.0

var _looks_left := 0.0
var _waited := 0.0
var _shakes_left := 0.0
var _falls_left := 0.0
var _has_thrown := false
var _was_near := true
var _spot := Vector2.ZERO

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	reset()


func reset() -> void:
	_looks_left = 0.0
	_waited = 0.0
	_shakes_left = 0.0
	_falls_left = 0.0
	_was_near = true
	_put_brush_back()
	_turn_head(1.0)


func _process(delta: float) -> void:
	var is_near := _player.is_on_floor() and _player.global_position.distance_to(global_position) < hears
	if is_near and not _was_near:
		_looks_left = looks
	_was_near = is_near
	_looks_left = maxf(_looks_left - delta, 0.0)
	_waited = _waited + delta if _is_waited_for() else 0.0
	if _waited > patience and _shakes_left <= 0.0:
		_waited = patience - again
		_shakes_left = shakes
		_has_thrown = false
		paints.pause()
	if _shakes_left > 0.0:
		_shake(delta)
	if _falls_left > 0.0:
		_falls_left -= delta
		if _falls_left <= 0.0:
			lands.global_position = _spot
			lands.restart()
			patter.global_position = _spot
			patter.play()
	_turn_head(delta)


func _is_waited_for() -> bool:
	if not _player.is_on_floor() or absf(_player.velocity.x) > 5.0:
		return false
	return pot.is_at_its_side(_player) or pot.height > pot.rise * 0.5 and pot.is_under(_player)


func _shake(delta: float) -> void:
	_shakes_left -= delta
	if _shakes_left <= 0.0:
		_put_brush_back()
		return
	brush.scale.x = -1.0
	brush.rotation = swing * sin(_shakes_left / shakes * TAU * 3.0)
	if not _has_thrown and _shakes_left < shakes * 0.6:
		_has_thrown = true
		_throw()


func _throw() -> void:
	var body := _player.body_rect()
	_spot = Vector2(body.get_center().x - misses, body.end.y - 2.0)
	var way := _spot - thrown.global_position
	_falls_left = (toss + sqrt(toss * toss + 2.0 * GRAVITY * way.y)) / GRAVITY
	var start := Vector2(way.x / _falls_left, -toss)
	thrown.lifetime = _falls_left
	thrown.direction = start.normalized()
	thrown.initial_velocity_min = start.length() * 0.98
	thrown.initial_velocity_max = start.length() * 1.02
	thrown.restart()


func _put_brush_back() -> void:
	brush.scale.x = 1.0
	paints.play(&"paint")


func _turn_head(delta: float) -> void:
	var is_looking := _looks_left > 0.0 or _shakes_left > 0.0
	var is_left := is_looking and _player.global_position.x < global_position.x
	head.scale.x = -1.0 if is_left else 1.0
	var to := 0.0
	if is_looking:
		to = tilt * signf(_player.global_position.y - global_position.y - brush.position.y) * head.scale.x
	head.rotation = move_toward(head.rotation, to, 3.0 * delta)
