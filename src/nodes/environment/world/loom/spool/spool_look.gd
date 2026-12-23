class_name SpoolLook
extends Node2D
## What rolls turns in steps, its light stays where it is. The thread on it gets less with every px it goes.

## further than it goes between two frames: it was put back
const JUMP := 64.0

## px from the full reel to its last turns
@export var thread_px := 1150.0
## how often the picture looks the same in one turn
@export var symmetry := 4

var _gone := 0.0
var _at := Vector2.INF

@onready var _body: Node2D = get_parent()
@onready var _reel: Sprite2D = $Reel
@onready var _thread: Sprite2D = get_node_or_null(^"Thread")


func _ready() -> void:
	visibility_changed.connect(_wake)
	_wake()


func _process(_delta: float) -> void:
	var angle := _body.global_rotation
	rotation = -angle
	_reel.frame = int(fposmod(angle, TAU / symmetry) * symmetry / TAU * _reel.hframes) % _reel.hframes
	if _thread == null:
		return
	var way := _body.global_position - _at
	_at = _body.global_position
	_gone = _gone + absf(way.x) if way.length() < JUMP else 0.0
	_thread.frame = mini(int(_gone / thread_px * _thread.hframes), _thread.hframes - 1)


func _wake() -> void:
	_at = Vector2.INF
	set_process(is_visible_in_tree())
