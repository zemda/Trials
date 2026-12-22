class_name SheetSprite
extends Sprite2D
## kept as a sheet, its material reads the names of the tones


func _ready() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"tones", Sheet.shrink(texture))
