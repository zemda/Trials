class_name Flock
extends Node2D
## Birds that sit in a row and take off when the player comes by. They are back once nobody looks.

const BEAT := 17.0
const LIFT := 190.0
const FALL := 60.0
const TOP_SPEED := 95.0

@export var body: Texture2D
@export var head: Texture2D
@export var body_flying: Texture2D
@export var count := 5
@export var spread := 13.0
## px on screen between the player and the row that scare them
@export var shy := 70.0
@export var wing_color := Color(0.2, 0.2, 0.2)

var _at := PackedVector2Array()
var _speed := PackedVector2Array()
var _wait := PackedFloat32Array()
var _clock := 0.0
var _flown := false
var _player: Node2D


func _ready() -> void:
	_at.resize(count)
	_speed.resize(count)
	_wait.resize(count)
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var notifier := VisibleOnScreenNotifier2D.new()
	notifier.rect = Rect2(0.0, -8.0, count * spread, 8.0).grow(20.0)
	notifier.screen_exited.connect(_settle)
	add_child(notifier)
	_settle()


func _physics_process(delta: float) -> void:
	_clock += delta
	if not _flown:
		_flown = is_instance_valid(_player) and _player_distance() < shy
		return
	for i in count:
		_wait[i] -= delta
		if _wait[i] > 0.0:
			continue
		var drift := 14.0 * sin(_clock * 1.3 + i)
		_speed[i] += Vector2(drift, FALL - LIFT * maxf(_wing(i), 0.0)) * delta
		_speed[i] = _speed[i].limit_length(TOP_SPEED)
		_at[i] += _speed[i] * delta


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for i in count:
		if _flown and _wait[i] <= 0.0:
			_draw_flying(i)
		else:
			_draw_sitting(i)


func _draw_flying(i: int) -> void:
	draw_set_transform(_at[i].round(), 0.0, Vector2(signf(_speed[i].x), 1.0))
	draw_texture(body_flying, Vector2(-6.0, -3.0))
	for side: float in [-1.0, 1.0]:
		var elbow := Vector2(4.0 * side, -2.0 - 3.0 * _wing(i))
		draw_line(Vector2(0.0, -2.0), elbow, wing_color, 2.0)
		draw_line(elbow, elbow + Vector2(5.0 * side, 1.0 - 4.0 * _wing(i - 0.3)), wing_color, 1.5)


func _draw_sitting(i: int) -> void:
	var nod := 1.0 if sin(_clock * 0.9 + i * 2.4) > 0.86 else 0.0
	draw_set_transform(_at[i].round(), 0.0, Vector2(1.0 if hash(i) % 2 == 0 else -1.0, 1.0))
	draw_texture(body, Vector2(-6.0, -8.0))
	draw_texture(head, Vector2(1.0, -11.0 + nod))


func _wing(i: float) -> float:
	return sin(_clock * BEAT + i * 1.9)


func _settle() -> void:
	_flown = false
	for i in count:
		var uneven := float(hash(Vector2i(i, 7)) % 100) / 100.0
		_at[i] = Vector2((i + uneven * 0.7) * spread, 0.0)
		_wait[i] = uneven * 0.5
		_speed[i] = Vector2(120.0 * (float(hash(i) % 100) / 100.0 - 0.5), -46.0)


func _player_distance() -> float:
	var chest := _player.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT
	var here := to_local((get_viewport() as VistaPlane).behind(chest))
	return here.distance_to(Vector2(clampf(here.x, 0.0, count * spread), 0.0))
