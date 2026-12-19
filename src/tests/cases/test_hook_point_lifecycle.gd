extends "res://tests/hook_toy_test.gd"


func _wait_until_alive() -> void:
	for tick in 300:
		await get_tree().physics_frame
		if not player().is_dead and player().is_physics_processing():
			break
	await physics_frames(5)


func test_a_permanent_point_is_the_same_node_after_a_death() -> void:
	await build_arena()
	var permanent := add_hook_point(ARENA_ORIGIN, 0.0)
	var fragile := add_hook_point(ARENA_ORIGIN + Vector2(100, 0), 0.0, 1.0)
	await physics_frames(3)
	check(not permanent.is_in_group("storable"), "a permanent point is rebuilt on every death")
	check(fragile.is_in_group("storable"), "a point that can break is not restored after a death")
	player().die()
	await _wait_until_alive()
	check(is_instance_valid(permanent) and not permanent.is_queued_for_deletion(), "the permanent point was replaced by a death")


func test_a_broken_point_throws_debris_the_level_clears_on_death() -> void:
	await build_arena()
	var point := add_hook_point(ARENA_ORIGIN, 0.0, 1.0)
	await physics_frames(3)
	hook_without_a_shot(point.get_node("CollisionShape2D").global_position)
	await physics_frames(3)
	hook.cleanup_current_hook()
	await physics_frames(3)
	check(not is_instance_valid(point) or point.is_queued_for_deletion(), "the point did not break")
	var effect: Node2D = null
	for child in level.get_children():
		if child.get_script() == HookPoint.BREAK_EFFECT:
			effect = child
	if not check(effect != null, "no break effect"):
		return
	check(effect.is_in_group("debris"), "the break effect is not cleared by a death")
	check(effect.is_physics_processing() and not effect.is_processing(), "the break effect falls on the display frame rate")


func test_settled_point_stops_processing_while_aimed_or_hooked() -> void:
	await build_arena()
	var point := add_hook_point(ARENA_ORIGIN, 0.0)
	await physics_frames(3)
	point.set_aim(HookPoint.Aim.LOCKED, point.global_position)
	await physics_frames(15)
	check(not point.is_processing(), "aimed point kept processing after settling")
	hook_without_a_shot(point.get_node("CollisionShape2D").global_position)
	await physics_frames(20)
	check(not point.is_processing(), "hooked permanent point kept processing after jolt and flash")
	hook.cleanup_current_hook()
