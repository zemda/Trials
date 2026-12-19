class_name TideGate
extends Area2D

enum Mode { SET_SPEED, PAUSE }

const SPEED_GLYPH: Texture2D = preload("res://assets/sprites/world/tide/tide_gate_speed.svg")
const ARMED := Color(0.3, 1.0, 0.75)
const SPENT := Color(0.32, 0.32, 0.4)
const FILL_TOP := -32.0

@export var mode: Mode = Mode.SET_SPEED
## New speed in px/s, or seconds of pause.
@export var value: float = 20.0
@export var size: Vector2 = Vector2(32, 64)

var _used := false
var _drain := 0.0
var _flash := 0.0
var _clock := 0.0

@onready var _post: Sprite2D = $Post
@onready var _fill: Sprite2D = $Post/Fill
@onready var _glyph: Sprite2D = $Post/Glyph


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	$Shape.shape = shape
	body_entered.connect(_on_body_entered)
	var player := GameManager.get_player()
	if player:
		player.player_death.connect(_rearm)
	if mode == Mode.SET_SPEED:
		_glyph.texture = SPEED_GLYPH
	_post.position = Vector2(0.0, size.y * 0.5)
	_stand_on_floor()


func _exit_tree() -> void:
	var player := GameManager.get_player()
	if player and player.player_death.is_connected(_rearm):
		player.player_death.disconnect(_rearm)


func _rearm() -> void:
	_used = false
	_drain = 0.0
	_flash = 0.0


func _on_body_entered(body: Node2D) -> void:
	if _used or not body is Player:
		return
	var tide := get_tree().get_first_node_in_group("tide") as Tide
	if tide == null:
		return
	_used = true
	_drain = 1.0
	_flash = 1.0
	if mode == Mode.SET_SPEED:
		tide.set_speed(value)
	else:
		tide.pause_for(value)


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta * 3.0, 0.0)
	if _used:
		_drain = maxf(_drain - delta / value, 0.0) if mode == Mode.PAUSE and value > 0.0 else 0.0


func _process(delta: float) -> void:
	_clock += delta
	var level := _drain if _used else 1.0
	var height := _fill.texture.get_height()
	var rows := roundi(height * level)
	_fill.visible = rows > 0
	_fill.region_rect = Rect2(0.0, height - rows, _fill.texture.get_width(), rows)
	_fill.position.y = FILL_TOP + height - rows
	var lit := ARMED if level > 0.0 else SPENT
	var breath := 0.8 + 0.2 * sin(_clock * 2.5) if not _used else 1.0
	_glyph.modulate = (lit * breath).lerp(Color.WHITE, _flash)
	_glyph.modulate.a = 1.0
	_fill.modulate = ARMED.lerp(Color.WHITE, _flash)


func _stand_on_floor() -> void:
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var from := global_position
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, size.y * 0.5 + 16.0), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		_post.global_position = Vector2(global_position.x, hit.position.y).round()
		_post.reset_physics_interpolation()
