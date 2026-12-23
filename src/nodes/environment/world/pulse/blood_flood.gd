class_name BloodFlood
extends BloodLook
## its look needs room before the front and behind its start and has to know where in the beat it is

## px, foam, drops and foot reach so far past the front
@export var ahead := 150.0
## px, so far it is seen in the shaft it comes from
@export var behind := 176.0


func _ready() -> void:
	var look: ShaderMaterial = material
	look.set_shader_parameter(&"home", (get_parent() as Node2D).global_position)
	look.set_shader_parameter(&"ahead", ahead)


func fit(extent: Vector2) -> void:
	super(extent)
	size.x += behind + ahead
	position.x -= behind
