class_name HandArm
extends StaticBody2D
## The upper side of its arm, he can run up on it while the hand lies there.

const IN_FRONT := 3
const BEHIND_HIM := -1

@export var hand: BoneHand

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	hand.loomed.connect(_stand_at.bind(IN_FRONT))
	hand.struck.connect(_stand_at.bind(BEHIND_HIM))


func _physics_process(_delta: float) -> void:
	_shape.disabled = not hand.is_lying()
	position = hand.lands_at()
	rotation = hand.figure.arm_angle - PI * 0.5


func _stand_at(_place: Vector2, z: int) -> void:
	hand.figure.z_index = z
