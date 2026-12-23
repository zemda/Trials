class_name NearWater
extends ScreenQuad
## the ripples of open water close to the eye, they mirror the fog over the horizon

@export var look: ShaderMaterial


func _ready() -> void:
	shader_material = look
	super()


func build(_context: DepthContext) -> void:
	pass
