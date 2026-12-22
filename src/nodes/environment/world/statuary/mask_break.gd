class_name MaskBreak
extends Node
## The shield breaks this mask: with the first look thrown back a part falls off, with the second the rest and the wall behind.

signal cracked
signal burst

@export var mask: Mask
@export var first: Array[Node2D] = []
@export var rest: Array[Node2D] = []
@export var wall: FallingWall

var _is_cracked := false


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	mask.look.turned_back.connect(_on_turned_back)


func reset() -> void:
	_is_cracked = false
	_show(first, true)
	_show(rest, true)


func _on_turned_back() -> void:
	if not _is_cracked:
		_is_cracked = true
		_show(first, false)
		cracked.emit()
		return
	_show(rest, false)
	mask.go_blind()
	wall.fall()
	burst.emit()


func _show(parts: Array[Node2D], on: bool) -> void:
	for part in parts:
		part.visible = on
