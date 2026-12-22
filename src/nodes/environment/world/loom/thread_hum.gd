class_name ThreadHum
extends Area2D
## Where he stands in here his threads ring on their own, the farthest first. Once a life.

signal began

const TILE := 16.0

## in tiles
@export var size := Vector2i(2, 4)
## seconds from one to the next
@export var gap := 0.45
## px/s of the blow
@export var strength := 170.0

var _waiting: Array[ThreadLine] = []
var _left := 0.0
var _sung := false
var _player: Player

@onready var _shape: CollisionShape2D = $Shape


func _init() -> void:
	# after the spool has tied where he just landed
	process_physics_priority = 20


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	var box := RectangleShape2D.new()
	box.size = Vector2(size) * TILE
	_shape.shape = box
	body_entered.connect(_enter)
	body_exited.connect(_leave)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not _sung:
		# the last thread is only tied once he stands
		if _player == null or not _player.is_on_floor():
			return
		_begin()
	_left -= delta
	if _left > 0.0:
		return
	if _waiting.is_empty():
		set_physics_process(_player != null and not _sung)
		return
	_waiting.pop_front().hum(strength)
	_left = gap


func reset() -> void:
	_waiting.clear()
	_sung = false
	_player = null
	set_physics_process(false)


func _begin() -> void:
	_sung = true
	for line: ThreadLine in get_tree().get_nodes_in_group(ThreadLine.GROUP):
		if line.way == ThreadLine.Way.TIED and line.get_parent() is ThreadSpool:
			_waiting.append(line)
	var from := _player.global_position
	var far := func(line: ThreadLine) -> float: return ((line.left + line.right) * 0.5).distance_squared_to(from)
	_waiting.sort_custom(func(a: ThreadLine, b: ThreadLine) -> bool: return far.call(a) > far.call(b))
	# the first after he has stood a breath
	_left = gap
	began.emit()


func _enter(body: Node2D) -> void:
	_player = body as Player
	if not _sung:
		set_physics_process(true)


func _leave(_body: Node2D) -> void:
	_player = null
	if not _sung:
		set_physics_process(false)
