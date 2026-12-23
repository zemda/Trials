class_name MaskMirror
extends Node2D
## Throws the look of a mask back into the room from where it hangs, open and shut with its eyes. The shield breaks it.

signal broke
signal lids_moved(open: bool, glow: float)

@export var mask: Mask
@export var look: MaskLook
@export var whole: Node2D
@export var shards: Node2D

var is_broken := false


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	look.turned_back.connect(_break)
	mask.lids_moved.connect(_on_lids_moved)
	reset()


func reset() -> void:
	_set_broken(false)
	_on_lids_moved(mask.look.is_open, mask.look.modulate.a)


func _break() -> void:
	_on_lids_moved(false, 0.0)
	_set_broken(true)
	broke.emit()


func _set_broken(broken: bool) -> void:
	is_broken = broken
	whole.visible = not broken
	shards.visible = broken


func _on_lids_moved(open: bool, glow: float) -> void:
	if is_broken:
		return
	look.is_open = open
	look.modulate.a = glow
	lids_moved.emit(open, glow)
