extends TideState


func _enter() -> void:
	tide.rest()


func update(_delta: float) -> void:
	if tide.feet() < tide.start_height:
		tide.start()
