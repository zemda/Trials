extends FSMState


func _enter() -> void:
	var weaver := host as SmallWeaver
	weaver.rotation = 0.0
	weaver.figure.turn_over(false)
