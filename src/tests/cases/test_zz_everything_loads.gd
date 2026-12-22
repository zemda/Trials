extends TrialsTest
## named to sort last: the cases are dealt to the shards in turn, a name in the middle deals every later one anew


func test_every_script_and_scene_loads() -> void:
	var folders: Array[String] = ["res://"]
	# or what scenes share is read again for each of them
	var held: Array[Resource] = []
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for child in DirAccess.get_directories_at(folder):
			if not child.begins_with("."):
				folders.append(folder.path_join(child))
		for file in DirAccess.get_files_at(folder):
			var path := folder.path_join(file)
			if file.ends_with(".gd"):
				var script := load(path) as GDScript
				check(script != null and (script.can_instantiate() or script.is_abstract()), "%s does not load" % path)
			elif file.ends_with(".tscn"):
				held.append(load(path))
				check(held.back() != null and Array(ResourceLoader.get_dependencies(path)).all(_is_there), "%s does not load" % path)



## a scene still loads without one of its parts, only with a hole
func _is_there(dependency: String) -> bool:
	return ResourceLoader.exists(dependency.get_slice("::", 0)) or ResourceLoader.exists(dependency.get_slice("::", dependency.get_slice_count("::") - 1))
