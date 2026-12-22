class_name BiteLook
extends MouthLook
## two lips in the wall: they part before the beat, then the jaws shoot out

## s
const WARNS := 0.3
## px
const HIDDEN := 12.0
const PEEPS := 8.0
const PARTED := 5.0
const GAPES := 12.0

var _reach := 0.0

@onready var _heart := Heartbeat.of(self) as HeartClock
@onready var _jaw: Sprite2D = $Jaw
@onready var _left: Sprite2D = $Left
@onready var _right: Sprite2D = $Right


func _ready() -> void:
	_reach = _mouth.reach * Mouth.CELL
	# lit from above on either wall
	if global_transform.x.y < 0.0:
		scale.x = -1.0


func pose(shut: float, shake: float) -> void:
	_shut = shut
	_shake = shake


func _process(_delta: float) -> void:
	var out := 1.0 - absf(_shut)
	var parted := GAPES
	if out > 0.0:
		_jaw.position = Vector2(_shake, lerpf(-PEEPS, -_reach, out))
		_jaw.frame = 0 if out < 0.6 else 2
	else:
		var warns := clampf(1.0 - _heart.until_beat() / WARNS, 0.0, 1.0)
		_jaw.position = Vector2(0.0, lerpf(HIDDEN, -PEEPS, warns))
		_jaw.frame = 1
		parted = PARTED * warns
	_left.position.x = -parted
	_right.position.x = parted


func _draw() -> void:
	pass
