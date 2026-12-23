class_name MaskBreak
extends Node
## The shield breaks this mask: with the first look thrown back a part falls off, with the second the rest and the wall behind.

signal cracked
signal burst

@export var mask: Mask
@export var first: Array[Node2D] = []
@export var rest: Array[Node2D] = []
@export var wall: FallingWall
## px the eye that is left sees
@export var weak_far := 256.0

var _is_cracked := false

@onready var _far := mask.look.far


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	mask.look.turned_back.connect(_on_turned_back)


func reset() -> void:
	_is_cracked = false
	mask.look.far = _far
	_show(first, true)
	_show(rest, true)


func _on_turned_back() -> void:
	if not _is_cracked:
		_is_cracked = true
		_show(first, false)
		mask.look.far = weak_far
		cracked.emit()
		return
	_show(rest, false)
	mask.go_blind()
	wall.fall()
	burst.emit()


func _show(parts: Array[Node2D], on: bool) -> void:
	for part in parts:
		part.visible = on
