class_name HoundLateStep
extends Node

@onready var _hound: Hound = get_parent()


func _physics_process(delta: float) -> void:
	_hound.late_step(delta)
