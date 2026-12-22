extends WeaverState
## down out of the dark, without a sound

@export var takes := 0.95

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func update(delta: float) -> void:
	_time += delta
	var left := 1.0 - minf(_time / takes, 1.0)
	weaver.height = lerpf(weaver.stage.height, weaver.above, left * left * left) * Weaver.TILE
	for leg in weaver.legs:
		if leg.is_tucked() and leg.is_home_near():
			leg.go_home()


func _transition() -> int:
	return states.HANGS if _time >= takes else states.NONE
