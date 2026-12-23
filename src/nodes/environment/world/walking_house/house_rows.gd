class_name HouseRows
extends Node

const BEHIND := 211.0
const HALF := BEHIND * 0.5
const SETTLES := 5.0
const HIM := &"him"
# they open around him while they stand between him and the eye
const FRONTS: Array[ShaderMaterial] = [preload("res://levels/depth/life/herd/house_material.tres"), preload("res://levels/depth/life/herd/wall_in_front.tres")]

static var row := 0.0
static var _eye := 0.0
static var _last_eye := 0.0
static var _him := Vector2.ZERO
static var _him_before := Vector2.ZERO

# between the picture and the row, when he left a house on its way over
var _off := 0.0
var _goes_to := 0.0
var _fresh := true
var _opens := false


static func eye() -> float:
	return lerpf(_last_eye, _eye, Engine.get_physics_interpolation_fraction())


# where he is seen
static func him() -> Vector2:
	return _him_before.lerp(_him, Engine.get_physics_interpolation_fraction())


# only the picture, shapes would hang on the frame rate
static func show_at(item: Node2D, picture: Transform2D) -> void:
	var parent := item.get_parent() as Node2D
	RenderingServer.canvas_item_set_transform(item.get_canvas_item(), picture if parent == null else parent.global_transform.affine_inverse() * picture)


func _init() -> void:
	# after the houses
	process_physics_priority = -5
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _exit_tree() -> void:
	row = 0.0
	_cut()
	_open_around(Vector2.ZERO)


func reset() -> void:
	row = 0.0
	# the last picture stays until he is back
	_fresh = true


func _cut() -> void:
	_eye = row
	_last_eye = row
	_off = 0.0
	_goes_to = row


func _physics_process(delta: float) -> void:
	if _fresh:
		_cut()
		_fresh = false
	var house := WalkingHouse.mount()
	var player := GameManager.get_player()
	if house != null and player != null and player.is_on_floor() and not house.has_over():
		WalkingHouse.dismount()
		house = null
	var to := row if house == null else house.at.y
	if house != null:
		row = BEHIND if to > HALF else 0.0
	# a house on its way takes the picture along, a change of house does not cut it
	if absf(to - _goes_to) > HouseRows.BEHIND * 0.1:
		_off = _eye - to
	_goes_to = to
	_off *= exp(-SETTLES * delta)
	_last_eye = _eye
	_eye = to + _off
	_him_before = _him
	if player != null:
		_him = player.global_position


func _process(_delta: float) -> void:
	var opens := eye() > 1.0
	if opens or _opens:
		_open_around(him())
	_opens = opens


func _open_around(him: Vector2) -> void:
	for front in FRONTS:
		front.set_shader_parameter(HIM, Vector3(him.x, him.y, eye()))
