class_name HaulCord
extends HaulLift
## A dyed cord with a loop at its end, it hangs still until he stands in it.
## On the way up he hangs beside it, left and right swing him round.

const HOME := 64.0

## where it comes from, over the loop
@export var hangs_from := -272.0
@export var color := Color(0.72, 0.47, 0.86)
@export var width := 2.0
## px between his body and the middle of the loop
@export var reach := 6.0
## px it swings to the sides, and rad/s
@export var sway := 3.0
@export var sway_speed := 1.6
## px/s back down when he is up
@export var falls := 700.0
## px it shakes while it is tight
@export var tremble := 1.6
## px he hangs beside it, and s from one side to the other
@export var hangs := 16.0
@export var swing_time := 0.15

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _side := 1.0
var _swung := 0.0

@onready var _cord: Line2D = $Cord
@onready var _loop: Sprite2D = $Loop


func _ready() -> void:
	super()
	set_physics_process(false)
	_cord.width = width + 2.0
	_cord.points = PackedVector2Array([Vector2(0.0, hangs_from), Vector2.ZERO])
	_tie()


func pull(delta: float) -> Vector2:
	_from = _to
	_to = _loop_place()
	var speed := super(delta)
	if is_pulling():
		speed.x = _swing(delta)
	return speed


## it comes down again for the next one
func let_go() -> void:
	reset()


func _physics_process(_delta: float) -> void:
	if _stands_in():
		_to = _loop_place()
		_grip()
		_take()


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	if is_pulling():
		_loop.position = _from.lerp(_to, Engine.get_physics_interpolation_fraction()) + Vector2(sin(time * 95.0) * tremble, 0.0)
	else:
		_loop.position = _loop.position.move_toward(Vector2(sin(time * sway_speed) * sway, 0.0), falls * delta)
	_tie()


func _tie() -> void:
	_cord.set_point_position(1, _loop.position - Vector2(0.0, _loop.texture.get_height() * 0.5))
	_cord.default_color = color.lightened(0.35) if is_pulling() else color


func _loop_place() -> Vector2:
	return to_local(_player.body_rect().get_center()) * Vector2(0.5, 1.0)


func _grip() -> void:
	var aside := to_local(_player.global_position).x
	var held := Input.get_axis(&"move_left", &"move_right")
	_side = signf(held if held != 0.0 else aside + 0.001)
	_swung = asin(clampf(aside / hangs, -1.0, 1.0)) / (PI * 0.5)


## to the side of the last key, up at the top back to the middle
func _swing(delta: float) -> float:
	if Input.is_action_just_pressed(&"move_left"):
		_side = -1.0
	elif Input.is_action_just_pressed(&"move_right"):
		_side = 1.0
	_swung = move_toward(_swung, _side, 2.0 * delta / swing_time)
	var at := to_local(_player.global_position)
	var aim := sin(_swung * PI * 0.5) * hangs * minf((at.y - top) / HOME, 1.0)
	return clampf((aim - at.x) / delta, -400.0, 400.0)


func _is_around_him() -> bool:
	return _player.body_rect().grow(reach).has_point(global_position)


func _on_near_body_entered(_body: Node2D) -> void:
	set_physics_process(true)


func _on_near_body_exited(_body: Node2D) -> void:
	set_physics_process(false)
