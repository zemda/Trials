class_name LeapSound
extends ClockSound
## begins anew with every leap, once the lamp shows what is there

@export var lamp: LastLamp

var _since := 0.0


func _ready() -> void:
	super()
	_law.flow_changed.connect(_on_leap)


func _on_leap(flow: int) -> void:
	if flow > 0:
		_since = _time.now()


func _on_passed(ticks: int) -> void:
	var at := _time.now() - _since
	if ticks > 0 and not playing and lamp.is_lit and at < stream.get_length():
		play(at)
