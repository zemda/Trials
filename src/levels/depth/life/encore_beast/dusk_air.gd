class_name DuskAir
extends HerdAir

@export var ramp: Texture2D


func _ready() -> void:
	super()
	shader_material = shader_material.duplicate()
	shader_material.set_shader_parameter(&"fog_ramp", ramp)
	material = shader_material
