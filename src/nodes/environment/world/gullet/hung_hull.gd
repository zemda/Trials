class_name HungHull
extends Node2D
## a wreck that hangs in sinews over a way: a beat draws it up, and he holds it up while he is under it

signal drawn_up
signal let_down

const STIFFNESS := 700.0
const DAMPING := 30.0
const STILL := 0.002
## px before it in which he counts as under it
const BEFORE := 8.0
const THICKER := 0.3

## px a beat draws it up
@export var lift := 48.0

var _open := 0.0
var _speed := 0.0
var _up := false
var _under: Rect2
var _heart: Heartbeat

@onready var _player: Player = GameManager.get_player()
@onready var _hull: AnimatableBody2D = $Hull
@onready var _sinews: Array[Node] = $Sinews.get_children()


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	_heart = Heartbeat.of(self)
	_heart.beat.connect(set_physics_process.bind(true))
	var outline := ($Hull/Shape as CollisionPolygon2D).polygon
	_under = Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		_under = _under.expand(point)
	_under = (global_transform * _under).grow_individual(BEFORE, 0.0, BEFORE, 0.0)
	set_physics_process(false)


func reset() -> void:
	_open = 0.0
	_speed = 0.0
	_up = false
	_hang()
	_hull.reset_physics_interpolation()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var up := _heart.is_tense() or (_open > STILL and _under.intersects(_player.body_rect()))
	if up != _up:
		_up = up
		(drawn_up if up else let_down).emit()
	_speed += ((float(up) - _open) * STIFFNESS - _speed * DAMPING) * delta
	_open += _speed * delta
	if _heart.age > Heartbeat.SLACK and not up and absf(_open) + absf(_speed) < STILL:
		_open = 0.0
		_speed = 0.0
		set_physics_process(false)
	_hang()


func _hang() -> void:
	_hull.position.y = -lift * _open
	for sinew: Sprite2D in _sinews:
		var length := sinew.texture.get_height()
		sinew.scale = Vector2(1.0 + THICKER * _open, 1.0 - lift * _open / length)
