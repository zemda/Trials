class_name StageCamera
extends Camera2D

const FOLLOW := 6.0
## screen px
const BREATH := Vector2(9.0, 3.0)
const BREATH_TIME := Vector2(17.0, 11.0)
const OPENING := 26.0
const OPENING_TIME := 0.9

@export var wanderer: Wanderer

var anchor := Vector2.ZERO
## rests where he will stop until he is there
var waits := false

var _feet := Vector2.ZERO
var _time := 0.0
var _moving: Tween


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_callback = CAMERA2D_PROCESS_IDLE


func frame(new_anchor: Vector2, new_zoom: float, seconds: float) -> void:
	if anchor == Vector2.ZERO:
		anchor = new_anchor
		zoom = Vector2.ONE * new_zoom
		return
	if _moving != null:
		_moving.kill()
	_moving = create_tween().set_parallel().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_moving.tween_property(self, "anchor", new_anchor, seconds)
	_moving.tween_property(self, "zoom", Vector2.ONE * new_zoom, seconds)


func shift(by: Vector2) -> void:
	_feet += by


func _process(delta: float) -> void:
	_time += delta
	_feet = _feet.lerp(wanderer.goal() if waits else wanderer.feet(), 1.0 - exp(-FOLLOW * delta))
	var breath := BREATH * Vector2(sin(TAU * _time / BREATH_TIME.x), sin(TAU * _time / BREATH_TIME.y))
	breath.x -= OPENING * exp(-_time / OPENING_TIME)
	position = _feet + (get_viewport_rect().size * 0.5 - anchor + breath) / zoom
