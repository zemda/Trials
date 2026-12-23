class_name WeaverEyes
extends Node2D
## Two eyes that open behind the warp at his height and go along with him. Only a picture, for a plane behind the threads.

## px from this node, they are open while he is in it
@export var room := Rect2(-320.0, -160.0, 640.0, 320.0)
## px from him
@export var beside := Vector2(0.0, -4.0)
## px they look after him
@export var peers := Vector2(3.0, 2.0)
## they stay shut until this one has rung
@export var hum: ThreadHum
## seconds after its first thread
@export var waits := 2.4

var _was_in := false
var _left := 0.0
var _at := RigSpringVector.new(0.7, 1.0)
var _open := RigSpring.new(1.5, 0.6)

@onready var _pair: Node2D = $Pair


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	if hum != null:
		hum.began.connect(set_physics_process.bind(true))
	reset()


func reset() -> void:
	_was_in = false
	_left = waits if hum != null else 0.0
	set_physics_process(hum == null)
	_open.snap(0.0)
	_pair.visible = false


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	var player := GameManager.get_player()
	var him := to_local(player.global_position)
	var is_in := room.has_point(him) and not player.is_dead
	if not is_in and not _pair.visible:
		_was_in = false
		return
	var goal := him + beside
	var is_new := is_in and not _was_in and not _pair.visible
	if is_new:
		_at.snap(goal)
	_was_in = is_in
	_at.step(goal, delta)
	_open.step(float(is_in), delta)
	_pair.position = _at.value + (goal - _at.value).limit_length(120.0) / 120.0 * peers
	_pair.scale.y = maxf(_open.value, 0.0)
	if is_new:
		_pair.visible = true
		_pair.reset_physics_interpolation()
	elif not is_in and _open.value < 0.02:
		_pair.visible = false
