extends TrialsTest

const CHECKPOINT := preload("res://levels/checkpoint/Checkpoint.tscn")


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
