extends TrialsTest

const CHECKPOINT := preload("res://levels/checkpoint/Checkpoint.tscn")


func test_the_flag_moves_like_its_state_for_the_whole_fade() -> void:
	var checkpoint: Checkpoint = CHECKPOINT.instantiate()
	add_child(checkpoint)
	await physics_frames(1)
	var flag: ShaderMaterial = checkpoint.find_children("*", "ColorRect", false, false)[0].material
	var calm: float = flag.get_shader_parameter("wave_speed")
	checkpoint._activate()
	await physics_frames(5)
	check_near(flag.get_shader_parameter("wave_speed"), calm * 1.5, 0.001, "a lit flag waves faster from the start")
	await physics_frames(60)
	checkpoint.set_as_completed()
	var calm_frames := 0
	for i in 40:
		await physics_frames(1)
		if is_equal_approx(flag.get_shader_parameter("wave_speed"), calm):
			calm_frames += 1
	check(calm_frames == 0, "a passed flag waved like an untouched one for %d frames" % calm_frames)
	check_near(flag.get_shader_parameter("wave_speed"), calm * 0.7, 0.001, "a passed flag waves slower")
	checkpoint.free()


func test_lighting_one_flag_leaves_the_others_alone() -> void:
	var lit: Checkpoint = CHECKPOINT.instantiate()
	var other: Checkpoint = CHECKPOINT.instantiate()
	add_child(lit)
	add_child(other)
	await physics_frames(1)
	var other_flag: ShaderMaterial = other.find_children("*", "ColorRect", false, false)[0].material
	var before: Color = other_flag.get_shader_parameter("glow_color")
	lit._activate()
	await physics_frames(40)
	check(other_flag.get_shader_parameter("glow_color") == before, "lighting one flag recoloured another")
	lit.free()
	other.free()
