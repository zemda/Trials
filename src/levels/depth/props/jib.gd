class_name Jib
extends Support
## A mast with an arm that reaches out to what it carries.

## 1 when the mast stands to the right of it, -1 to the left
@export var side := 1.0:
	set(value):
		side = value
		if is_node_ready():
			_arm.scale.x = side

@onready var _arm: Node2D = $Arm


func _ready() -> void:
	super()
	_arm.scale.x = side
