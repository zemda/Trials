class_name MarkLamp
extends Node2D
## Hangs over the mark that still wants him. After deaths elsewhere it swings there anew and grows once.

const LINE := 900.0

@export var selves: Array[OldSelf]
## deaths elsewhere it looks on at
@export var patience := 2
@export var follows := 3.0
@export var swing_time := 1.7
## share of its light it grows by, and s that takes
@export var grows := 0.9
@export var growing := 1.6

@onready var _light: Node2D = $Body/Light
@onready var _body: Node2D = $Body
@onready var _spot: Sprite2D = $Spot

var _speed := 0.0
var _angle := 0.0
var _turn := 0.0
var _power := 1.0
var _since := INF
var _made := 0
var _misses := 0
var _player: Player


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_player = GameManager.get_player()
	_made = _count_made()
	_hang_over_mark()


func reset() -> void:
	var made := _count_made()
	_misses = _misses + 1 if made == _made else 0
	_made = made
	if _misses < patience or _next() == null:
		return
	_misses = 0
	_since = 0.0
	global_position.x = _player.global_position.x
	_speed = 0.0
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var next := _next()
	var before := _speed
	if next != null:
		var away := next.mark.global_position.x - global_position.x
		_speed += (away * follows * follows - _speed * 2.0 * follows) * delta
	else:
		_speed = move_toward(_speed, 0.0, 400.0 * delta)
	position.x += _speed * delta
	var pull := TAU / swing_time
	_turn += (-sin(_angle) * pull * pull - (_speed - before) / delta * 0.0018 - _turn * 0.8) * delta
	_angle += _turn * delta
	_since += delta
	_power = move_toward(_power, float(next != null), delta * 2.0)


func _process(_delta: float) -> void:
	_body.rotation = _angle
	var grown := 1.0 + grows * sin(PI * minf(_since / growing, 1.0))
	_light.modulate.a = _power * grown
	_spot.modulate.a = _power * grown
	_spot.scale.x = 0.8 + 0.2 * grown
	_spot.position.x = -sin(_angle) * _spot.position.y


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0.0, -LINE), Color(0.2, 0.15, 0.1), 2.0)
	draw_line(Vector2.ZERO, Vector2(0.0, -LINE), Color(0.36, 0.27, 0.18), 1.0)


func _hang_over_mark() -> void:
	var next := _next()
	if next != null:
		global_position.x = next.mark.global_position.x


func _next() -> OldSelf:
	for old in selves:
		if old.part == null:
			return old
	return null


func _count_made() -> int:
	return selves.reduce(func(sum: int, old: OldSelf) -> int: return sum + int(old.part != null), 0)
