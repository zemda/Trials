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
## it has laid them down beside it and only stands there, turned the way of along
@export var rests := false

@onready var _blades: Array[Node2D] = [$Rig/Scissors/Left, $Rig/Scissors/Right]


func _ready() -> void:
	super()
	if rests:
		_lay_down()


## 0 is open, 1 is shut
func pose_scissors(closed: float) -> void:
	var angle := deg_to_rad(open) * 0.5 * (1.0 - closed)
	_blades[0].rotation = -angle
	_blades[1].rotation = angle


func _lay_down() -> void:
	var scissors := $Rig/Scissors as Node2D
	scissors.reparent(self, false)
	scissors.position = Vector2(-signf(along) * 14.0, -3.0)
	scissors.rotation = -signf(along) * PI * 0.5
	pose_scissors(1.0)


func look() -> void:
	fsm.change_state_to(fsm.states["LOOK"])


func reset() -> void:
	super()
	pose_scissors(1.0 if rests else 0.0)
