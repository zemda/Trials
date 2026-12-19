extends TideState


func runs() -> bool:
	return true


func update(delta: float) -> void:
	var feet := tide.feet()
	tide.rise(delta, feet)
	if feet >= tide.surface_y():
		tide.catch()
