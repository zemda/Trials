class_name StruckSound
extends ClockSound
## sounds from the strike of a lightning on, and breaks off with the world like all others

@export var bolt: Lightning

var _struck := INF


func _ready() -> void:
	super()
	bolt.struck.connect(func() -> void: _struck = _time.now())


func _on_passed(ticks: int) -> void:
	var at := _time.now() - _struck
	if ticks < 0 or playing or at < 0.0 or at >= stream.get_length():
		return
	if global_position.distance_to(GameManager.get_player().global_position) <= max_distance:
		play(at)
