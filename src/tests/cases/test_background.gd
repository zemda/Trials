extends TrialsTest

const SHADER_DIR := "res://assets/shaders/"


func test_every_shader_compiles() -> void:
	# A shader that fails to compile prints SHADER ERROR, which fails the run, and ends up without uniforms.
	var count := 0
	for file in DirAccess.get_files_at(SHADER_DIR):
		if not file.ends_with(".gdshader"):
			continue
		var shader := load(SHADER_DIR + file) as Shader
		check(shader != null, "%s loads" % file)
		if shader != null and shader.code.contains("uniform "):
			check(shader.get_shader_uniform_list().size() > 0, "%s compiles" % file)
		count += 1
	check(count >= 8, "found the shaders (%d)" % count)
