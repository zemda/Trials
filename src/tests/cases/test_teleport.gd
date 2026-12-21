extends "res://tests/cases/grapple_test.gd"

const TELEPORT_SCENE := preload("res://levels/teleport_area/TeleportArea.tscn")
const JUMP := Vector2(-500, 0)
const ARRIVES_AT_TICK := 7
const MOVES_AT_TICK := 8


func _teleport_under_player(jump: Vector2) -> Area2D:
	var teleport: Area2D = TELEPORT_SCENE.instantiate()
	teleport.correct_chance = 1.0
	teleport.position = player().global_position
	teleport.get_node("HappyPath").position = jump
	teleport.get_node("SadPath").position = jump
	level.add_child(teleport)
	return teleport


func test_teleporting_while_hooked_drops_the_hook() -> void:
	await build_arena()
	fill(-80, 12, 80, 14)
	await physics_frames(3)
	var point := add_hook_point(ARENA_ORIGIN + Vector2(160, 40), 0.0)
	await reset_player(ARENA_ORIGIN + Vector2(100, 189), 10)
	shoot_at(point.get_node("CollisionShape2D").global_position)
	await physics_frames(20)
	if not check(hook.is_hooked(), "the hook point was not hooked"):
		return
	var target := player().global_position + JUMP
	_teleport_under_player(JUMP)
	await physics_frames(60)
	check(not hook.is_hooked(), "the hook stayed on the hook point the player teleported away from")
	check(player().fsm.current_state.state_name != &"GRAPPLING", "the player is still grappling after the teleport")
	check(player().global_position.distance_to(target) < 60.0,
			"the player was pulled %d px back from where the teleport put them" % roundi(player().global_position.distance_to(target)))


func test_the_teleport_holds_the_player_for_the_same_ticks_at_any_frame_rate() -> void:
	await build_arena()
	fill(-80, 12, 80, 14)
	await physics_frames(3)
	for phase in 5:
		await reset_player(ARENA_ORIGIN + Vector2(100, 189), 10 + phase)
		var target := player().global_position + JUMP
		var teleport := _teleport_under_player(JUMP)
		press("move_right")
		var arrived_at := -1
		var moved_at := -1
		for tick in 40:
			await get_tree().physics_frame
			var x := player().global_position.x
			if arrived_at < 0 and absf(x - target.x) < 0.01:
				arrived_at = tick
			if arrived_at >= 0 and moved_at < 0 and x > target.x + 0.01:
				moved_at = tick
		teleport.queue_free()
		check(arrived_at == ARRIVES_AT_TICK and moved_at == MOVES_AT_TICK,
				"arrived on tick %d and moved on from tick %d, at 60 fps on %d and %d" % [arrived_at, moved_at, ARRIVES_AT_TICK, MOVES_AT_TICK])
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))
