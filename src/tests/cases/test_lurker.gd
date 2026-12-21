extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const LURKER := "res://nodes/enemy/lurker/lurker.tscn"
const SKY := Vector2(0.0, -6000.0)


func _lurker(at: Vector2) -> LurkingEnemy:
	var lurker: LurkingEnemy = load(LURKER).instantiate()
	get_tree().current_scene.add_child(lurker)
	lurker.global_position = at
	return lurker


func test_a_respawned_lurker_keeps_its_ceiling() -> void:
	await load_level(LEVEL)
	var lurker := _lurker(SKY)
	await physics_frames(2)
	var manager := get_tree().get_first_node_in_group("level_manager")
	manager._store_initial_level_state()
	manager._recreate_nodes()
	await physics_frames(ceili(manager.respawn_delay * Engine.physics_ticks_per_second) + 30)
	var found: LurkingEnemy = null
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is LurkingEnemy and node != lurker and node.global_position.distance_to(SKY) < 1.0:
			found = node
	if check(found != null, "the lurker is re-created on its spot"):
		check(found.home.distance_to(SKY) < 1.0,
				"its ceiling is where it was placed (%s)" % found.home)
		found.queue_free()
