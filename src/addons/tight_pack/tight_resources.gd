@tool
extends EditorExportPlugin
## Does what the export does with text scenes and resources, but compressed, which makes them a quarter of the size.

const FOLDER := "res://.godot/exported/"
const BINARY: Dictionary[String, String] = {"tscn": "scn", "tres": "res"}


func _get_name() -> String:
	return "TightResources"


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if not BINARY.has(path.get_extension()):
		return
	# as the game reads it, uncached another of two parts with the same id wins
	var resource := load(path)
	if resource == null:
		return
	_mend_materials(resource, {})
	var file := FOLDER + "tight-%s-%s.%s" % [path.md5_text(), path.get_file().get_basename(), BINARY[path.get_extension()]]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if ResourceSaver.save(resource, file, ResourceSaver.FLAG_COMPRESS) == OK:
		add_file(file, FileAccess.get_file_as_bytes(file), true)
		DirAccess.remove_absolute(file)


func _mend_materials(value: Variant, seen: Dictionary[Resource, bool]) -> void:
	if value is Array:
		for one: Variant in value:
			_mend_materials(one, seen)
	elif value is Dictionary:
		for key: Variant in value:
			_mend_materials(value[key], seen)
	elif value is Resource and not seen.has(value) and (seen.is_empty() or value.is_built_in()):
		seen[value] = true
		if value is ShaderMaterial:
			_write_floats(value as ShaderMaterial)
		for property: Dictionary in value.get_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE:
				_mend_materials(value.get(property.name), seen)


# godot forgets a whole number in a float uniform as soon as the material is saved, or copied for each scene
func _write_floats(material: ShaderMaterial) -> void:
	if material.shader == null or material.resource_local_to_scene:
		return
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		var number: Variant = material.get_shader_parameter(uniform.name)
		if uniform.type == TYPE_FLOAT and number is int:
			material.set_shader_parameter(uniform.name, float(number))
