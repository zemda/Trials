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


func _find_rope() -> Rope:
	for node in level.find_children("*", "Node2D", true, false):
		if node is Rope:
			return node
	return null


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


func test_teleporting_while_swinging_lets_go_of_the_rope() -> void:
	await use_level("res://levels/level01/Level01.tscn")
	var rope := _find_rope()
	if not check(rope != null, "Level 1 has no rope"):
		return
	var spot := Vector2.INF
	for drop in range(0, 400, 2):
		player().teleport(rope.global_position + Vector2(0, drop))
		if Rope.find_in_reach(player()) == rope:
			spot = player().global_position
			break
	if not check(spot != Vector2.INF, "found no place to grab the rope"):
		return
	await reset_player(spot + Vector2(0, 20), 0)
	press("attach_rope")
	await get_tree().physics_frame
	release("attach_rope")
	await physics_frames(20)
	if not check(player().fsm.current_state.state_name == &"SWINGING", "the player did not grab the rope"):
		return
	var target := player().global_position + Vector2(-300, -100)
	_teleport_under_player(Vector2(-300, -100))
	await physics_frames(60)
	check(player().fsm.current_state.state_name != &"SWINGING" and not player().is_attached_to_rope,
			"the player still holds the rope after teleporting away from it")
	check(absf(player().global_position.x - target.x) < 40.0,
			"the rope pulled the player %d px back from where the teleport put them" % roundi(absf(player().global_position.x - target.x)))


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


func test_the_portal_keeps_its_markers_and_takes_its_flash_with_it() -> void:
	await build_arena()
	fill(-80, 12, 80, 14)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(100, 189), 10)
	var root_children := get_tree().root.get_child_count()
	var teleport := _teleport_under_player(JUMP)
	await physics_frames(3)
	check(teleport.has_node("HappyPath") and teleport.has_node("SadPath"), "the portal deleted its own destination markers")
	teleport.free()
	GameManager.enable_player_input()
	await physics_frames(30)
	check(get_tree().root.get_child_count() == root_children, "a portal freed mid-jump left its flash behind")
