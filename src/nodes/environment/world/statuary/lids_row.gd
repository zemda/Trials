class_name LidsRow
extends Node2D
## From its place on her lids keep no even time. Every try begins the same row, so it can be learned.

@export var mask: Mask
## s they stay open, s they are shut after it, s into that when she only hisses, 0 never
@export var looks: PackedVector3Array

var _on := false
var _next := 0
var _hiss := 0.0
var _even := Vector2.ZERO
var _player: Player


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_player = GameManager.get_player()
	_even = Vector2(mask.open_for, mask.shut_for)
	mask.opened.connect(_on_opened)
	mask.closed.connect(_on_closed)


func _physics_process(delta: float) -> void:
	if _on != (_player.global_position.x > global_position.x):
		_begin(not _on)
	if _hiss > 0.0:
		_hiss -= delta
		if _hiss <= 0.0:
			mask.stirred.emit()


# it stands before the mask, which begins its try with the even time
func reset() -> void:
	_begin(false)


func _begin(on: bool) -> void:
	_on = on
	_next = 0
	_hiss = 0.0
	_keep()


func _keep() -> void:
	mask.open_for = looks[_next].x if _on else _even.x
	mask.shut_for = looks[_next].y if _on else _even.y


func _on_opened() -> void:
	_hiss = 0.0


func _on_closed() -> void:
	if _on:
		_hiss = looks[_next].z
		_next = (_next + 1) % looks.size()
		_keep()
