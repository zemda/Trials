extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const PROJECTILE := preload("res://nodes/projectile/Projectile.tscn")
const NOWHERE := Vector2(-40000.0, -6000.0)


func _shot(at: Vector2, from: Vector2, velocity: Vector2) -> Projectile:
	var shot: Projectile = PROJECTILE.instantiate()
	get_tree().current_scene.add_child(shot)
	shot.global_position = at
	shot.shooter_position = from
	shot.velocity = velocity
	return shot


func test_a_missed_shot_does_not_fly_forever() -> void:
	await load_level(LEVEL)
	var shot := _shot(NOWHERE, NOWHERE, Vector2(80.0, -300.0))
	await physics_frames(300)
	check(not is_instance_valid(shot), "a shot that hit nothing is gone after five seconds")


func test_a_respawn_clears_shots_in_flight() -> void:
	await load_level(LEVEL)
	var shot := _shot(NOWHERE, NOWHERE, Vector2.ZERO)
	var manager := get_tree().get_first_node_in_group("level_manager")
	manager._recreate_nodes()
	await physics_frames(ceili(manager.respawn_delay * Engine.physics_ticks_per_second) + 30)
	check(not is_instance_valid(shot), "the respawn removed the shot")


func test_a_shot_from_straight_above_still_knocks_back() -> void:
	await load_level(LEVEL)
	await physics_frames(10)
	var feet: Vector2 = player().global_position
	var shot := _shot(feet + Vector2(0.0, -50.0), feet + Vector2(0.0, -120.0), Vector2(0.0, 120.0))
	for i in 60:
		await get_tree().physics_frame
		if not is_instance_valid(shot):
			break
	check(not is_instance_valid(shot), "staging: the shot hit the player")
	check(player()._knockback_velocity != Vector2.ZERO, "the hit pushes the player")
