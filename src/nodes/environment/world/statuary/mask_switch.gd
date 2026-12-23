class_name MaskSwitch
extends Node2D
## on as long as its mask looks to the other side than it did when he came

@export var mask: Mask
@export var channel := ""
@export var symbol := -1

@onready var _first := mask.side()


func _init() -> void:
	add_to_group(SwitchTarget.TRIGGERS)


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	SwitchLink.bump()


func is_on() -> bool:
	return is_node_ready() and mask.side() != _first


func snapshot_on() -> bool:
	return false
