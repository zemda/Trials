class_name Cabinet
extends Gamble
## A magician's cabinet. He gets in, it knocks and rattles, and he steps out of the one ahead or the one behind.

@export var box: Node2D
@export var door: Node2D
@export var ahead_box: Node2D
@export var behind_box: Node2D
@export var confetti: CPUParticles2D

var _seated := Vector2.ZERO


func _ready() -> void:
	super()
	ahead_box.position = ahead * TILE
	behind_box.position = behind * TILE


func _point(lean: float) -> void:
	box.rotation = 0.0 if _show == null else lean * 0.05


func _seat() -> Vector2:
	return global_position


func _play() -> void:
	super()
	_player.visible = false
	door.visible = true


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
