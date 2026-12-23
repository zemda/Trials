class_name HandArm
extends StaticBody2D
## The upper side of its arm, he can run up on it while the hand lies there.

const IN_FRONT := 3
const BEHIND_HIM := -1
## s until the light lies on it
const LIGHTS_UP := 0.25

@export var hand: BoneHand
## what gets a rim of light as long as it is the way up
@export var lit: Array[ShaderMaterial]

var _rim := 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	hand.loomed.connect(_stand_at.bind(IN_FRONT))
	hand.struck.connect(_stand_at.bind(BEHIND_HIM))


func _physics_process(_delta: float) -> void:
	_shape.disabled = not hand.is_lying()
	position = hand.lands_at()
	rotation = hand.figure.arm_angle - PI * 0.5


func _process(delta: float) -> void:
	var wants := 1.0 if hand.is_lying() else 0.0
	if _rim == wants:
		return
	_rim = move_toward(_rim, wants, delta / LIGHTS_UP)
	for bone in lit:
		bone.set_shader_parameter(&"rim_power", _rim)
		bone.set_shader_parameter(&"rim_from", global_position)


func _stand_at(_place: Vector2, z: int) -> void:
	hand.figure.z_index = z
