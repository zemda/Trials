extends StalactiteState


func _enter() -> void:
	rock.restore_body()


func pose() -> void:
	var t := clampf(float(ticks) / Stalactite.GROW_TICKS, 0.0, 1.0)
	var eased := 1.0 + 2.70158 * pow(t - 1.0, 3.0) + 1.70158 * pow(t - 1.0, 2.0)
	rock.sprite.scale = Vector2(lerpf(0.6, 1.0, t), clampf(eased, 0.0, 1.2))


func _transition() -> int:
	if ticks >= Stalactite.GROW_TICKS:
		return states.HANGING
	return states.NONE
