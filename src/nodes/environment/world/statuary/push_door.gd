class_name PushDoor
extends StaticBody2D
## a stone leaf that swings away as long as he leans on it, edge on it lets him by

const FRAME := Color(0.42, 0.42, 0.42)

## px, its origin is the middle of the foot of the shut leaf
@export var size := Vector2(48.0, 80.0)
## s of pushing until it is open
@export var heft := 1.6
## the side it swings to, 1 right and -1 left, he pushes from the other one
@export_range(-1, 1, 2) var way := 1

@export_storage var _kept := 0.0
var _open := 0.0
var _player: Player

@onready var _shape: CollisionShape2D = $Shape
@onready var _art: Sprite2D = $Art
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
	_swing()


func _physics_process(delta: float) -> void:
	var shoved := _open < 1.0 and _shoved()
	if shoved:
		_open = minf(_open + delta / heft, 1.0)
		_swing()
	_grind.follow(size.x / heft if shoved else 0.0)


## doorway and the edge it hangs on
func _draw() -> void:
	draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), FRAME, false, 1.0)
	draw_rect(Rect2(way * size.x * 0.5 - 2.0, -size.y, 4.0, size.y), FRAME)


func keep() -> void:
	_kept = _open


func reset() -> void:
	_open = _kept
	_swing()
	_grind.hush()


## px of leaf still in his way
func left_px() -> float:
	return size.x * (1.0 - _open)


func wall_rect() -> Rect2:
	var left := left_px()
	if left <= 0.0:
		return Rect2()
	return Rect2(global_position + Vector2(way * (size.x * 0.5 - left) - (left if way < 0 else 0.0), -size.y), Vector2(left, size.y))


func _swing() -> void:
	var leaf := wall_rect()
	_shape.set_deferred("disabled", not leaf.has_area())
	_art.visible = leaf.has_area()
	if not leaf.has_area():
		return
	(_shape.shape as RectangleShape2D).size = leaf.size
	_shape.position = leaf.get_center() - global_position
	_art.position = leaf.position - global_position
	_art.region_rect = Rect2(Vector2.ZERO, leaf.size)


func _shoved() -> bool:
	if _player.is_dead or Input.get_axis(&"move_left", &"move_right") * way <= PlayerGaze.DEAD_ZONE or not _player.is_on_floor():
		return false
	var body := _player.body_rect()
	var leaf := wall_rect()
	var gap := leaf.position.x - body.end.x if way > 0 else body.position.x - leaf.end.x
	return absf(gap) < 4.0 and body.end.y > leaf.position.y and body.position.y < leaf.end.y
