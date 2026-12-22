extends WeaverState
## it has caught her, she drops and looks at what holds her

@export var takes := 0.9

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func update(delta: float) -> void:
	_time += delta
	weaver.rise(delta)


func _transition() -> int:
	if _time < takes:
		return states.NONE
	return states.HANGS if weaver.beat.runs or not weaver.stage.loom_runs else states.PULLS
