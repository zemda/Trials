class_name DuskAir
extends HerdAir
## The fog of the valley in colours of its own, for a view he runs in front of.

@export var ramp: Texture2D


func _ready() -> void:
	super()
	shader_material = shader_material.duplicate()
	shader_material.set_shader_parameter(&"fog_ramp", ramp)
	material = shader_material
