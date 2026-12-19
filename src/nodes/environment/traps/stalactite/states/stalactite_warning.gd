extends StalactiteState


func is_lethal() -> bool:
	return rock.deadly_when_hanging


func warn_ticks() -> int:
	return int(round(rock.warn_time * Engine.physics_ticks_per_second))


func update(_delta: float) -> void:
	if ticks % 9 == 1:
		rock.puff_dust()


func pose() -> void:
	var total := maxf(1.0, rock.warn_time * Engine.physics_ticks_per_second)
	var progress := clampf(float(ticks) / total, 0.0, 1.0)
	rock.sprite.position.x += sin(float(ticks) * 2.3) * lerpf(0.4, 1.6, progress)
	if float(ticks) > total - 3.0:
		rock.sprite.position.y += 1.0


func _transition() -> int:
	if ticks >= warn_ticks():
		return states.FALLING
	return states.NONE
