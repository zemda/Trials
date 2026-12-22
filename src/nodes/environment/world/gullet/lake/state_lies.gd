extends LakeState


func update(delta: float) -> void:
	if not lake.run(delta):
		lake.set_physics_process(false)
