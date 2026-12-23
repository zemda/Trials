class_name CameraFrame
extends Node2D

const TILE := 16.0
## in tiles, where he has to be
@export var size := Vector2i(52, 30)
## middle of the picture, from here
@export var middle := Vector2.ZERO
## in tiles, a picture larger than the view goes with him up to its edges
@export var picture := Vector2i.ZERO

var _aloft := 0.0
var _player: Player


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_player = GameManager.get_player()


func reset() -> void:
	if not is_instance_valid(_player):
		return
	if _has_him():
		_player.camera.limits.claim(self, _edges())
	else:
		_player.camera.limits.forget(self)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or not _player.is_node_ready():
		return
	_aloft = 0.0 if _player.is_on_floor() else _aloft + delta
	if not _player.camera.may_go(_aloft):
		return
	if _has_him():
		_player.camera.limits.claim(self, _edges())
	else:
		_player.camera.limits.drop(self)


func _has_him() -> bool:
	return Rect2(Vector2(size) * TILE * -0.5, Vector2(size) * TILE).has_point(to_local(_player.global_position))


func _middle() -> Vector2:
	return global_position + middle


func _edges() -> Vector4:
	var half := _player.camera.half_view().max(Vector2(picture) * TILE * 0.5)
	var from := (_middle() - half).floor()
	var to := (_middle() + half).ceil()
	return Vector4(from.x, from.y, to.x, to.y)
