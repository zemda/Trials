class_name Flock
extends Node2D
## Creatures that sit in a row, look up at the player and leave when he comes by. They are back once nobody looks, or once he is gone when they only hide.

signal flew_up

const BEAT := 17.0
const LIFT := 190.0
const FALL := 60.0
const TOP_SPEED := 95.0
const RUN := 80.0
## px to the side of a creature from which its head is turned all the way
const BESIDE := 70.0
## seconds he has to be gone until what hides comes back
const RELIEVED := 1.0

## none when it is part of what they sit on
@export var body: Texture2D
@export var head: Texture2D
@export var body_flying: Texture2D
@export var count := 5
@export var spread := 13.0
## px on screen between the player and the row that scare them, 0 for never
@export var shy := 70.0
@export var wing_color := Color(0.2, 0.2, 0.2)
## px/s more for those that fly, a wind or a bird close to the eye
@export var carried := Vector2.ZERO
## they do not fly but hide and show body_flying meanwhile, eyes that shut
@export var stays := false
## from their spot to where those run that hide, away from him to this side or the other, best behind something
@export var hole := Vector2.ZERO
@export_group("Pictures")
## pictures of the head side by side, from looking left to looking right, a single one never turns
@export var looks := 1
## px on screen from which they notice him
@export var sight := 320.0
## pictures of a beat of the wings or a step side by side in body_flying, a single one gets wings of lines
@export var beats := 1
## upper left corners from the spot they sit on: body, head, body_flying
@export var body_corner := Vector2(-6.0, -8.0)
@export var head_corner := Vector2(1.0, -11.0)
@export var flying_corner := Vector2(-6.0, -3.0)

var _spots := PackedVector2Array()
var _delay := PackedFloat32Array()
var _at := PackedVector2Array()
var _speed := PackedVector2Array()
var _gazes: Array[Gaze] = []
var _clock := 0.0
var _fright := 0.0
var _away := 1.0
var _calm := 0.0
var _player: Node2D


func _ready() -> void:
	for i in count:
		var uneven := float(hash(Vector2i(i, 7)) % 100) / 100.0
		_spots.append(Vector2((i + uneven * 0.7) * spread, 0.0))
		_delay.append(uneven * 0.5)
		_gazes.append(Gaze.new(looks, hash([Vector2i(global_position), i])))
	_speed.resize(count)
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var enabler := VisibleOnScreenEnabler2D.new()
	enabler.rect = Rect2(0.0, -8.0, count * spread, 8.0).grow(maxf(20.0, -head_corner.y))
	enabler.screen_exited.connect(_settle)
	add_child(enabler)
	add_to_group(LevelManager.RESETS)
	_settle()


func reset() -> void:
	_settle()


func startle() -> void:
	if _fright == 0.0:
		flew_up.emit()
		_fright = 0.001


func _physics_process(delta: float) -> void:
	_clock += delta
	var him := _player_here()
	var gap := him.distance_to(Vector2(clampf(him.x, 0.0, count * spread), 0.0))
	_calm = 0.0 if gap < shy else _calm + delta
	if _calm == 0.0 or (_fright > 0.0 and not (stays and _calm > RELIEVED)):
		if _fright == 0.0:
			flew_up.emit()
			_away = 1.0 if him.x < count * spread * 0.5 else -1.0
		_fright += delta
	else:
		_fright = 0.0
	for i in count:
		var leaves := _fright > _delay[i]
		if leaves and not stays:
			_fly(i, delta)
		elif leaves or _at[i] != _spots[i]:
			_run(i, _spots[i] + hole * Vector2(_away, 1.0) * float(leaves), delta)
		else:
			_gazes[i].follow(clampf((him.x - _at[i].x) / BESIDE, -1.0, 1.0) * _side(i) if gap < sight else INF, delta)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for i in count:
		if _fright > _delay[i] or _at[i] != _spots[i]:
			_draw_leaving(i)
		else:
			_draw_sitting(i)


func _draw_leaving(i: int) -> void:
	draw_set_transform(_at[i].round(), 0.0, Vector2(_heading(i), 1.0))
	_draw_picture(body_flying, beats, int(fposmod(_clock * BEAT + i * 1.9, TAU) / TAU * beats), flying_corner)
	if stays or beats > 1:
		return
	for side: float in [-1.0, 1.0]:
		var elbow := Vector2(4.0 * side, -2.0 - 3.0 * _wing(i))
		draw_line(Vector2(0.0, -2.0), elbow, wing_color, 2.0)
		draw_line(elbow, elbow + Vector2(5.0 * side, 1.0 - 4.0 * _wing(i - 0.3)), wing_color, 1.5)


func _draw_sitting(i: int) -> void:
	var nod := 1.0 if sin(_clock * 0.9 + i * 2.4) > 0.86 else 0.0
	draw_set_transform(_at[i].round(), 0.0, Vector2(_side(i), 1.0))
	if body != null:
		draw_texture(body, body_corner)
	_draw_picture(head, looks, _gazes[i].picture, head_corner + Vector2(0.0, nod))


func _draw_picture(strip: Texture2D, pictures: int, which: int, corner: Vector2) -> void:
	var size := strip.get_size() / Vector2(pictures, 1.0)
	draw_texture_rect_region(strip, Rect2(corner, size), Rect2(Vector2(which * size.x, 0.0), size))


# to the side first, then down or up
func _run(i: int, goal: Vector2, delta: float) -> void:
	if not is_equal_approx(_at[i].x, goal.x):
		goal.y = _at[i].y
	_at[i] = _at[i].move_toward(goal, RUN * delta)


func _fly(i: int, delta: float) -> void:
	var drift := 14.0 * sin(_clock * 1.3 + i)
	_speed[i] += Vector2(drift, FALL - LIFT * maxf(_wing(i), 0.0)) * delta
	_speed[i] = _speed[i].limit_length(TOP_SPEED)
	_at[i] += (_speed[i] + carried) * delta


func _wing(i: float) -> float:
	return sin(_clock * BEAT + i * 1.9)


func _heading(i: int) -> float:
	var way := _speed[i].x + carried.x
	if stays:
		way = hole.x * (_away if _fright > _delay[i] else -_away)
	return _side(i) if is_zero_approx(way) else signf(way)


# half of them sit the other way round, not a head on a painted body
func _side(i: int) -> float:
	return 1.0 if body == null or hash(i) % 2 == 0 else -1.0


func _settle() -> void:
	_fright = 0.0
	_at = _spots.duplicate()
	for i in count:
		_speed[i] = Vector2(120.0 * (float(hash(i) % 100) / 100.0 - 0.5), -46.0)
		_gazes[i].forget()


func _player_here() -> Vector2:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	if not is_instance_valid(_player):
		return Vector2.INF
	return VistaPlane.seen_from(self, _player.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT)
