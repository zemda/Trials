class_name Watchers
extends SeenStone
## Statues that want to face him. They turn while they stand behind his back and are found turned.

const VEIL := &"veil"
## px he has to be past one before it follows him
const PAST := 48.0

## the ones that turn, drawn as they look to the right
@export var turning: Array[Sprite2D] = []
## s one is gone in the dark while it turns
@export_range(0.05, 2.0) var turn := 0.5

var _left := PackedFloat32Array()


func _ready() -> void:
	super()
	_left.resize(turning.size())


func _process(delta: float) -> void:
	super(delta)
	var him := _gaze.eyes().x
	for i in turning.size():
		var statue := turning[i]
		var away := him - statue.global_position.x
		if _gaze.sees(statue.global_position):
			_wait(i, 0.0)
		elif _left[i] > 0.0:
			var before := _left[i]
			_wait(i, maxf(before - delta / turn, 0.0))
			if before > 0.5 and _left[i] <= 0.5:
				statue.scale.x = -statue.scale.x
		elif absf(away) > PAST and away * statue.scale.x < 0.0:
			_wait(i, 1.0)


func _wait(i: int, left: float) -> void:
	if _left[i] == left:
		return
	_left[i] = left
	turning[i].set_instance_shader_parameter(VEIL, absf(1.0 - 2.0 * left))
