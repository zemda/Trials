class_name VistaMotes
extends CPUParticles2D

const MOTE := preload("res://assets/shaders/depth/vista_mote.gdshader")

var _here := false


func _process(_delta: float) -> void:
	position = (get_viewport() as VistaPlane).middle()
	if not _here:
		_here = true
		restart()
