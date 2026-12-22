extends WeaverState
## her own line has snapped, she hangs in his, and that gives way fibre by fibre

@export var every := 1.1

var _left := 0.0


func _enter() -> void:
	_left = every


func update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = every
		weaver.shudder(55.0)
		weaver.fray.snap()


func _exit() -> void:
	weaver.fray.take_off()
