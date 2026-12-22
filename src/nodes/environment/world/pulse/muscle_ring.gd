class_name MuscleRing
extends StaticBody2D

signal turned(solid: bool)
signal trembled

const CELL := 16.0
const DRAWN_FOR := Vector2(5.0, 2.0)
const SHAKE := 1.5
const STIFFNESS := 700.0
const DAMPING := 30.0
const DRAWN := 30.0
const NARROW := 0.55
const LIGHT_SHUT := 0.16
const LIPS := "res://assets/sprites/world/pulse/ring/%s_%dx%d.svg"

## tiles across the opening and through it, turn the node for a ring in a wall
@export var wide := 5
@export var thick := 2
## the glow of the outside that comes through while it is open
@export var daylight := true
## tiles its lips are painted for
@export var lips_for := DRAWN_FOR
## something holds it open: it rests open and a beat shuts it
@export var held := false:
	set(value):
		held = value
		set_physics_process(true)

var _way: Rect2
var _open := 0.0
var _speed := 0.0
var _heart: Heartbeat
var _trembles := false

@onready var _player: Player = GameManager.get_player()
@onready var _shape: CollisionShape2D = $Shape
@onready var _left: Node2D = $Left
@onready var _right: Node2D = $Right
@onready var _light: CanvasItem = $Light


func _ready() -> void:
	_heart = Heartbeat.of(self)
	_heart.beat.connect(set_physics_process.bind(true))
	var box := RectangleShape2D.new()
	box.size = Vector2(wide, thick) * CELL
	_shape.shape = box
	_shape.position = Vector2(0.0, -box.size.y * 0.5)
	_way = global_transform * (_shape.transform * box.get_rect())
	_shape.disabled = held
	_open = float(held)
	_light.visible = daylight
	_find_lips()
	_lay_out()


func _physics_process(delta: float) -> void:
	var open := _heart.is_tense() != held or (_shape.disabled and _way.intersects(_player.body_rect()))
	if open != _shape.disabled:
		_shape.disabled = open
		turned.emit(not open)
		if open:
			_drop_rider()
	if _heart.is_trembling() != _trembles:
		_trembles = not _trembles
		if _trembles:
			trembled.emit()
	_speed += ((float(open) - _open) * STIFFNESS - _speed * DAMPING) * delta
	_open += _speed * delta
	_lay_out()
	if _heart.age > Heartbeat.SLACK and open == held and absf(_open - float(held)) + absf(_speed) < 0.002:
		set_physics_process(false)


# who stood on it has to be airborne like after a jump, else he cannot steer the fall
func _drop_rider() -> void:
	var feet := _player.body_rect()
	feet.size.y += 2.0
	if _player.is_on_floor() and not _player.is_hooked() and _way.intersects(feet):
		_player.launch(_player.velocity)


## where a spot of the shut ring is now, px along it from its middle, for what holds on to it
func carried(at: float) -> float:
	return at * lerpf(1.0, NARROW, _open) + signf(at) * DRAWN * wide / DRAWN_FOR.x * _open


func _lay_out() -> void:
	var size := Vector2(wide, thick) / DRAWN_FOR
	var lips := Vector2(wide, thick) / lips_for
	var width := lerpf(1.0, NARROW, _open) * lips.x
	var out := DRAWN * size.x * _open + (sin(_heart.age * 90.0) * SHAKE if _heart.is_trembling() else 0.0)
	_left.position.x = -out
	_right.position.x = out
	_left.scale = Vector2(width, lips.y)
	_right.scale = Vector2(-width, lips.y)
	_light.scale = size
	_light.modulate.a = lerpf(LIGHT_SHUT, 1.0, clampf(_open, 0.0, 1.0))


## the picture for its size, unless somebody gave it lips of his own
func _find_lips() -> void:
	var file := LIPS % ["wall" if absf(global_transform.x.y) > 0.7 else "floor", wide, thick]
	if lips_for != DRAWN_FOR or (_left as Sprite2D).texture == null or not ResourceLoader.exists(file):
		return
	lips_for = Vector2(wide, thick)
	var picture: Texture2D = load(file)
	var half := Vector2(picture.get_width() * 0.5, picture.get_height())
	for lip: Sprite2D in [_left, _right]:
		lip.texture = picture
		lip.region_enabled = true
		lip.region_rect = Rect2(Vector2(half.x if lip == _right else 0.0, 0.0), half)
		lip.flip_h = lip == _right
		lip.offset = Vector2(-half.x, -(half.y + thick * CELL) * 0.5)
