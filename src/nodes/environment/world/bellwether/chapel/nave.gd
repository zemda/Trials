class_name ChapelNave
extends StaticBody2D

const FALLS := 5.2

@onready var _hole: CollisionShape2D = $FloorBell
@onready var _lip: CollisionShape2D = $Coping
@onready var _water: Area2D = $Water
@onready var _water_shape: CollisionShape2D = $Water/Shape
@onready var _front: StaticBody2D = $Front

var _parts: Array[CollisionShape2D] = []
var _closes := false
var _turn := 0.0
var _speed := -1.0


func _ready() -> void:
	_parts.assign(find_children("*", "CollisionShape2D", false))


func reset() -> void:
	_lip.set_deferred("disabled", false)
	position.y = 0.0
	_turn = 0.0
	_speed = -1.0
	_front.rotation = 0.0
	pass_him(false)


# while she comes down her floor lets him through
func pass_him(on: bool) -> void:
	_closes = not on
	if on:
		for part in _parts:
			part.one_way_collision = true


func opens() -> float:
	return _turn


func tear_open(torn: bool) -> void:
	_hole.set_deferred("disabled", torn)
	_water_shape.set_deferred("disabled", torn)


func fall_open() -> void:
	_lip.set_deferred("disabled", true)
	_speed = 0.08


func _physics_process(delta: float) -> void:
	if _closes:
		_close()
	if _speed < 0.0 or _turn >= PI * 0.5:
		return
	_speed += FALLS * sin(_turn + 0.06) * delta
	_turn = minf(_turn + _speed * delta, PI * 0.5)
	_front.rotation = _turn


# each part as soon as he is out of it
func _close() -> void:
	var player := GameManager.get_player()
	var body := player.body_rect() if player != null else Rect2()
	_closes = false
	for part in _parts:
		var size := (part.shape as RectangleShape2D).size
		if part.one_way_collision and Rect2(part.global_position - size * 0.5, size).intersects(body):
			_closes = true
		else:
			part.one_way_collision = false
