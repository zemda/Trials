class_name TrimmingWeaver
extends SmallWeaver
## Trims the hem over it with scissors taller than he is, snip by snip along the cloth and back.

## px along the hem, minus is to the left
@export var along := -96.0
@export var step := 12.0
@export var pace := 26.0
## seconds from snip to snip
@export var every := 1.25
## degrees the blades stand open
@export var open := 32.0

@onready var _blades: Array[Node2D] = [$Rig/Scissors/Left, $Rig/Scissors/Right]


## 0 is open, 1 is shut
func pose_scissors(closed: float) -> void:
	var angle := deg_to_rad(open) * 0.5 * (1.0 - closed)
	_blades[0].rotation = -angle
	_blades[1].rotation = angle


func reset() -> void:
	super()
	pose_scissors(0.0)
