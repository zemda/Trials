class_name HeartLight
extends Node2D
## fills the heart of a figure with light

@export var rig: PlayerRig

@onready var _show: AnimationPlayer = $Show


func _ready() -> void:
	set_process(false)
	_show.animation_finished.connect(_rest.unbind(1))


func beat() -> void:
	set_process(true)
	_show.play(&"beat")


func _rest() -> void:
	set_process(false)


func _process(_delta: float) -> void:
	var layout: RigLayout = rig.view.layout
	var middle := layout.torso[layout.heart_top - layout.torso_top] + layout.heart_shift
	global_position = rig.view.to_global(layout.origin + Vector2(middle, layout.heart_top) * RigPose.CELL)
