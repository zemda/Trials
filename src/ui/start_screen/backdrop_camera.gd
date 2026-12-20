extends Camera2D

## peak speed in px per second
@export var drift_speed: float = 24.0
## how far the camera swings from its start, the moon layer does not repeat
@export var travel: float = 2400.0

var _origin_x: float
var _time: float


func _ready() -> void:
	_origin_x = position.x


func _process(delta: float) -> void:
	_time += delta
	var phase := _time * 2.0 * drift_speed / travel
	position.x = _origin_x + travel * 0.5 * (1.0 - cos(phase))
