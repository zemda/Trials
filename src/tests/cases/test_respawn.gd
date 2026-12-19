extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"


func _storables() -> Array[Node]:
	return get_tree().get_nodes_in_group("storable").filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


func _paths() -> Array[String]:
	var paths: Array[String] = []
	for node in _storables():
		paths.append(str(node.get_path()))
	paths.sort()
	return paths


func _wait_for_respawn(level: LevelManager) -> void:
	for i in 300:
		await get_tree().physics_frame
		if not player().is_dead and not level.is_respawning():
			break
	await physics_frames(2)


func test_a_death_right_after_the_load_keeps_every_object() -> void:
	await load_level(LEVEL)
	GameManager.prepare_for_new_game()
	GameManager.load_level(LEVEL)
	await SceneChanger.scene_loaded
	var level := get_tree().current_scene as LevelManager
	var before := _paths()
	check(not before.is_empty(), "the level has objects to restore")
	player().die()
	await _wait_for_respawn(level)
	check(_paths() == before, "a death in the first frames lost objects (%d of %d left)" % [_paths().size(), before.size()])
	player().die()
	await _wait_for_respawn(level)
	check(_paths() == before, "the next death still restores every object")


func test_rebuilt_objects_are_ready_where_they_were_placed() -> void:
	var level := await load_level(LEVEL) as LevelManager
	var ceilings: Array[Vector2] = []
	for node in _storables():
		if node is LurkingEnemy:
			ceilings.append(node._original_ceiling_position)
	ceilings.sort()
	check(not ceilings.is_empty(), "the level has lurkers")
	var before := _paths()
	player().die()
	await _wait_for_respawn(level)
	var again: Array[Vector2] = []
	for node in _storables():
		if node is LurkingEnemy:
			again.append(node._original_ceiling_position)
	again.sort()
	check(again == ceilings, "rebuilt lurkers took their ceiling at %s, not %s" % [again, ceilings])
	check(_paths() == before, "rebuilt objects keep their names and parents")
