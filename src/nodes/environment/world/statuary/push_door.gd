class_name PushDoor
extends StaticBody2D
## a stone leaf that swings as long as he leans on it, edge on it lets him by

## as far as it goes
signal swung

## px, its origin is the middle of the foot of the shut leaf
@export var size := Vector2(48.0, 80.0)
## s of pushing until it is open
@export var heft := 1.6
## the side it swings to, 1 right and -1 left, he pushes from the other one
@export_range(-1, 1, 2) var way := 1
## it stands open, he pushes it shut
@export var shuts := false

@export_storage var _kept := 0.0
var _turned := 0.0
var _player: Player

@onready var _shape: CollisionShape2D = $Shape
@onready var _frame: Sprite2D = $Frame
@onready var _art: Sprite2D = $Art
@onready var _edge: Sprite2D = $Edge
@onready var _grind: StoneGrind = $Grind


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(LevelManager.KEEPS)
	add_to_group(StoneFigure.WALLS)
	process_physics_priority = -20


func _ready() -> void:
	_player = GameManager.get_player()
	_shape.shape = RectangleShape2D.new()
	_hang()
	_swing()


func _physics_process(delta: float) -> void:
	var shoved := _turned < 1.0 and _shoved()
	if shoved:
		_turned = minf(_turned + delta / heft, 1.0)
		_swing()
		if _turned == 1.0:
			swung.emit()
	_grind.follow(size.x / heft if shoved else 0.0)


## doorway and the edge it hangs on
func _hang() -> void:
	_frame.scale.x = signf(_hinge())
	_frame.position = Vector2(-_hinge(), -size.y)
	var thick := 10.0 if shuts else 4.0
	_edge.region_rect = Rect2((_edge.texture.get_width() - thick) * 0.5, 0.0, thick, size.y)
	_edge.position = Vector2(_hinge() - thick * 0.5, -size.y)


func keep() -> void:
	_kept = _turned


func reset() -> void:
	_turned = _kept
	_swing()
	_grind.hush()


## px of leaf still in his way
func left_px() -> float:
	return size.x * (_turned if shuts else 1.0 - _turned)


func wall_rect() -> Rect2:
	var left := left_px()
	if left <= 0.0:
		return Rect2()
	return Rect2(global_position + Vector2(_hinge() - (left if _hinge() > 0.0 else 0.0), -size.y), Vector2(left, size.y))


## px, the edge it hangs on: the far one if it opens, the one beside him if it shuts
func _hinge() -> float:
	return size.x * (-0.5 if shuts else 0.5) * way


func _swing() -> void:
	var leaf := wall_rect()
	_shape.set_deferred("disabled", not leaf.has_area())
	_art.visible = leaf.has_area()
	if not leaf.has_area():
		return
	(_shape.shape as RectangleShape2D).size = leaf.size
	_shape.position = leaf.get_center() - global_position
	_art.position = leaf.position - global_position
	_art.scale = leaf.size / _art.texture.get_size()


func _shoved() -> bool:
	if _player.is_dead or Input.get_axis(&"move_left", &"move_right") * way <= PlayerGaze.DEAD_ZONE or not _player.is_on_floor():
		return false
	var body := _player.body_rect()
	var edge := _hinge() if shuts else _hinge() - way * left_px()
	var gap := (global_position.x + edge) * way - (body.end.x if way > 0 else -body.position.x)
	return absf(gap) < 4.0 and body.end.y > global_position.y - size.y and body.position.y < global_position.y
