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


func test_a_respawn_clears_shots_in_flight() -> void:
	await load_level(LEVEL)
	var shot := _shot(NOWHERE, NOWHERE, Vector2.ZERO)
	var manager := get_tree().get_first_node_in_group("level_manager")
	manager._recreate_nodes()
	await physics_frames(ceili(manager.respawn_delay * Engine.physics_ticks_per_second) + 30)
	check(not is_instance_valid(shot), "the respawn removed the shot")
