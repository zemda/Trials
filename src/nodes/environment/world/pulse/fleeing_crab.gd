class_name FleeingCrab
extends PulseCrab
## runs away for good when the heart it fears beats

## px of its way each frame of the walk lasts
const STRIDE := 14.0
const GONE := 900.0

@export var fears: Heartbeat
## px/s, minus to the left
@export var runs := -420.0

var _flees := false


func _ready() -> void:
	super()
	add_to_group(LevelManager.RESETS)
	fears.beat.connect(_flee)


func _physics_process(delta: float) -> void:
	if not _flees:
		super(delta)
		return
	global_position.x += runs * delta
	var way := absf(global_position.x - _home)
	_picture.frame = int(way / STRIDE) % STEPS
	if way > GONE:
		hide()
		set_physics_process(false)


func reset() -> void:
	_flees = false
	global_position.x = _home
	show()
	set_physics_process(true)


func _flee() -> void:
	_flees = true
