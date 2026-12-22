class_name CaughtPaint
extends Node
## gives the shader of its parent the time of the air as `clock`, in seconds

const CLOCK := &"clock"

## seconds it has been going on when the level starts
@export var before := 0.0

var _time: AirTime
var _shown := NAN

@onready var _paint := (get_parent() as CanvasItem).material as ShaderMaterial


func _ready() -> void:
	_time = AirTime.of(self)
	_paint.set_shader_parameter(CLOCK, before)
	set_process(_time != null)


func _process(_delta: float) -> void:
	if _time.seconds != _shown:
		_shown = _time.seconds
		_paint.set_shader_parameter(CLOCK, _shown + before)
