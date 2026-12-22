extends FSMState


func _enter() -> void:
	host.down = 1.0
	host.gap = Vector2.ZERO
	host.close()


func update(_delta: float) -> void:
	host.watch()
