class_name HerdAir
extends ScreenQuad

const MATERIAL := preload("res://levels/depth/life/herd/air_material.tres")


## the far edge of the water goes over into the fog, for a view from high up
@export_range(0.0, 1.0) var melts := 0.0
## world x from which on it does
@export var melts_from := -100000.0
## world y of the water at the play plane
@export var water := 648.0


func _ready() -> void:
	shader_material = MATERIAL
	shader_material.set_shader_parameter(&"water", water)
	shader_material.set_shader_parameter(&"melts", melts)
	shader_material.set_shader_parameter(&"melts_from", melts_from)
	super()


func build(_context: DepthContext) -> void:
	pass
