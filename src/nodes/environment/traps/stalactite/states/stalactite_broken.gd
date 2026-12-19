extends StalactiteState


func _enter() -> void:
	rock.shatter()


func _transition() -> int:
	if rock.regrow_time > 0.0 and ticks >= int(round(rock.regrow_time * Engine.physics_ticks_per_second)):
		return states.GROWING
	return states.NONE
