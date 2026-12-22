class_name VistaMotes
extends CPUParticles2D
## Dust that hangs in the light of its plane, new motes come where the view is.

const MOTE := preload("res://assets/shaders/depth/vista_mote.gdshader")

var _here := false


func _process(_delta: float) -> void:
	position = (get_viewport() as VistaPlane).middle()
	if not _here:
		_here = true
		restart()
