class_name HerdStretch
extends Node2D

## x of the middle of the view between which it is there
@export var from := 0.0
@export var to := 0.0
## px before and behind in which the fog gives it free
@export var fades := 240.0

var _there := -1.0


func _process(_delta: float) -> void:
	var x := DepthPlane.view_center(get_viewport()).x
	var there := clampf(minf(x - from, to - x) / fades + 1.0, 0.0, 1.0)
	if there == _there:
		return
	if (there > 0.0) != visible or _there < 0.0:
		visible = there > 0.0
		for child in get_children():
			child.process_mode = PROCESS_MODE_INHERIT if visible else PROCESS_MODE_DISABLED
	_there = there
	modulate.a = there
