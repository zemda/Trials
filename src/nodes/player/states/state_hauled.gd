extends PlayerState
## a thread or a line carries him, it says when he is free again

var hauler: Hauler


func _exit() -> void:
	hauler.let_go()


func update(delta: float) -> void:
	player.velocity = hauler.pull(delta)
	player.update_animations(0)


func _transition() -> int:
	return states.NONE if hauler.is_pulling() else states.JUMP
