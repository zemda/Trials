extends CrusherState


func update(_delta: float) -> void:
	if ticks % 8 == 1:
		crusher.puff_warning_dust()


func pose() -> void:
	var progress := clampf(float(ticks) / float(crusher.warn_ticks()), 0.0, 1.0)
	crusher.art.position.x = sin(float(ticks) * 2.1) * lerpf(0.3, 1.4, progress)
	crusher.art.position.y = -Crusher.WINDUP * progress * progress


func _transition() -> int:
	if ticks >= crusher.warn_ticks():
		return states.SLAM
	return states.NONE
