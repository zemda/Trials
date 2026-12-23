class_name NearWater
extends ScreenQuad

@export var look: ShaderMaterial


func _ready() -> void:
	shader_material = look
	super()


func build(_context: DepthContext) -> void:
	pass
