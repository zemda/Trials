class_name SwingsOnBeat
extends Swing
## Jerks on every beat

const TURNS := 9.0
const CALMS := 2.2
const OVER := 3.0

## in radians
@export var jerk := 0.04

var _age := OVER


func _ready() -> void:
	# its place is one on a plane, the room there is not its own
	Heartbeat.of(get_viewport()).beat.connect(_start)


func _process(delta: float) -> void:
	super(delta)
	_age += delta
	if _age < OVER:
		rotation += jerk * sin(_age * TURNS) * exp(-_age * CALMS)


func _start() -> void:
	if can_process():
		_age = 0.0
