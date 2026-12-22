class_name BeastSheet
extends Sprite2D
## A sheet of the beast on a plane of the vista, in a quarter of the memory of its drawings.

## what light gets through it from behind
@export var thin: Texture2D


func _ready() -> void:
	var skin := material as ShaderMaterial
	var tones := Sheet.shrink(texture)
	skin.set_shader_parameter(&"tones", tones)
	skin.set_shader_parameter(&"named", not tones.is_empty())
	if thin != null:
		skin.set_shader_parameter(&"thin_tones", Sheet.shrink(thin))
		skin.set_shader_parameter(&"thin", thin)
