class_name HerdMist
extends ScreenQuad

const MATERIAL := preload("res://levels/depth/life/herd/mist_material.tres")


## world y of the water at the play plane
@export var water := 648.0


func _ready() -> void:
	shader_material = MATERIAL
	shader_material.set_shader_parameter(&"water", water)
	super()


func build(_context: DepthContext) -> void:
	pass
