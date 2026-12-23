class_name Cabinet
extends Gamble
## A magician's cabinet. He gets in, it knocks and rattles, and he steps out of the one ahead or the one behind.
## A jump in there bursts it open at once, then the lamp that burns is where he comes out.

@export var box: Node2D
@export var door: Node2D
@export var ahead_box: Node2D
@export var behind_box: Node2D
@export var confetti: CPUParticles2D

## times a second the lamps change while he is inside
@export var rattles := 5.0

var _seated := Vector2.ZERO
var _is_shut := false


func _ready() -> void:
	super()
	ahead_box.position = ahead * TILE
	behind_box.position = behind * TILE


func _physics_process(delta: float) -> void:
	if _is_shut and Input.is_action_just_pressed(&"move_up"):
		_burst(_ahead if _ahead.lit else _behind)
	super(delta)


func _point(lean: float) -> void:
	box.rotation = 0.0 if _show == null else lean * 0.05


func _seat() -> Vector2:
	return global_position


func _play() -> void:
	_player.carry(Vector2.ZERO)
	_player.visible = false
	door.visible = true
	_is_shut = true
	_show = create_tween()
	_show.pause()
	_show.tween_method(_spin, _phase, _phase + rattles * fuse, fuse)
	_show.tween_callback(func() -> void: _burst(_ahead if _is_lucky else _behind))


func _burst(way: GambleWay) -> void:
	_is_shut = false
	_ahead.lit = way == _ahead
	_behind.lit = way == _behind
	_show.kill()
	_show = create_tween()
	_show.pause()
	_show.tween_callback(_throw.bind(way))
	_show.tween_method(func(part: float) -> void: _fly_to(way.at(part)), 0.0, 1.0, flight)
	_show.tween_callback(_set_down.bind(way))


func _throw(way: GambleWay) -> void:
	super(way)
	door.visible = false
	box.rotation = 0.0
	_seated = way.at(1.0)
	_player.global_position = _seated
	_player.camera.cut()


func _fly_to(_to: Vector2) -> void:
	if _player.is_carried:
		_player.velocity = Vector2.ZERO


func _set_down(way: GambleWay) -> void:
	_player.visible = true
	confetti.global_position = _seated
	confetti.restart()
	super(way)
