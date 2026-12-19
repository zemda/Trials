extends "res://tests/cases/grapple_test.gd"
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=test_grapple_lifecycle

## Distance and angle from the hand to a ceiling hook point, and the tick on which the player starts grappling at 60 fps; -1 is a miss.
const HOOK_TICKS := [
	[30.0, 30.0, 2], [55.0, 0.0, 4], [55.0, 30.0, 3], [70.0, 30.0, 5], [133.0, 0.0, 9],
	[333.0, 0.0, 24], [470.0, 30.0, 35], [495.0, 0.0, 37], [495.0, 30.0, 36], [512.0, 30.0, -1],
]


func test_the_hook_lands_on_the_same_tick_at_any_frame_rate() -> void:
	await build_arena()
	fill(-80, 12, 80, 14)
	await physics_frames(3)
	var feet := ARENA_ORIGIN + Vector2(0, 189)
	var hand := feet + Vector2(0, -13)
	for case in HOOK_TICKS:
		var direction := Vector2.UP.rotated(deg_to_rad(case[1]))
		var point := add_hook_point(hand + direction * case[0] + Vector2(-16, 0), 0.0)
		await physics_frames(3)
		await reset_player(feet, 20)
		shoot_at(hand + direction * (case[0] + 2.5))
		var grappling_at := -1
		for tick in 60:
			await get_tree().physics_frame
			if player().fsm.current_state.state_name == &"GRAPPLING":
				grappling_at = tick
				break
		check(grappling_at == case[2], "%d px at %d degrees: grappling from tick %d, at 60 fps it is %d" % [case[0], case[1], grappling_at, case[2]])
		point.queue_free()
		await physics_frames(2)
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))


func test_no_hook_is_shot_while_dead() -> void:
	await build_arena()
	fill(-20, 12, 20, 14)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 10)
	player().die()
	press("grapple")
	await get_tree().physics_frame
	check(hook.get_anchor() == null, "a hook was shot on the tick the player died")
	var hooked := false
	for tick in 240:
		await get_tree().physics_frame
		hooked = hooked or hook.is_hooked()
	check(not hooked, "a hook shot while dead attached")
	check(get_tree().get_nodes_in_group("grapple_anchor").is_empty(), "an anchor is left in the tree")


func test_leaving_the_level_while_hooked_drops_the_hook() -> void:
	await use_level("res://levels/level03/Level03.tscn")
	var point: HookPoint = null
	for node in level.find_children("*", "Area2D", true, false):
		if node is HookPoint and node.rotation == 0.0:
			point = node
			break
	if not check(point != null, "Level 3 has no ceiling hook point"):
		return
	point.is_one_time_use = false
	var center: Vector2 = point.get_node("CollisionShape2D").global_position
	await reset_player(center + Vector2(-60, 120), 20)
	shoot_at(center)
	for tick in 40:
		await get_tree().physics_frame
		if hook.is_hooked():
			break
	await physics_frames(10)
	if not check(hook.is_hooked(), "the hook point was not hooked"):
		return
	level.complete()
	await SceneChanger.scene_loaded
	var hooked_ticks := 0
	for tick in 30:
		await get_tree().physics_frame
		if hook.is_hooked():
			hooked_ticks += 1
	check(hooked_ticks <= 1, "the hook from the last level stayed attached for %d ticks" % hooked_ticks)
	check(player().fsm.current_state.state_name != &"GRAPPLING", "the player is still grappling in the next level")
	check(get_tree().get_nodes_in_group("grapple_anchor").is_empty(), "the last level's anchor is still in the tree")


func test_a_hook_landing_as_the_player_grabs_a_rope_is_dropped() -> void:
	await use_level("res://levels/level01/Level01.tscn")
	var rope: Rope = null
	for node in level.find_children("*", "Node2D", true, false):
		if node is Rope:
			rope = node
			break
	if not check(rope != null, "Level 1 has no rope"):
		return
	var in_reach: Array[Vector2] = []
	for drop in range(0, 400, 2):
		player().teleport(rope.global_position + Vector2(0, drop))
		if Rope.find_in_reach(player()) == rope:
			in_reach.append(player().global_position)
	if not check(not in_reach.is_empty(), "found no place to grab the rope"):
		return
	var spot := in_reach[floori(in_reach.size() / 2.0)]
	await reset_player(spot, 0)
	hook.fsm.current_state._is_button_held = true
	press("grapple")
	press("attach_rope")
	await get_tree().physics_frame
	release("attach_rope")
	player().teleport(spot)
	player().velocity = Vector2.ZERO
	hook_without_a_shot(spot + Vector2(120, -60))
	await get_tree().physics_frame
	if not check(player().fsm.current_state.state_name == &"SWINGING", "the player did not grab the rope"):
		return
	check(not player().can_grapple(), "the player can grapple while holding a rope")
	await get_tree().physics_frame
	check(not hook.is_hooked(), "the hook stayed attached while the player holds a rope")
	await physics_frames(10)
	press("jump_off_rope")
	await get_tree().physics_frame
	release("jump_off_rope")
	var grappled := false
	for tick in 30:
		await get_tree().physics_frame
		grappled = grappled or hook.is_hooked() or player().fsm.current_state.state_name == &"GRAPPLING"
	check(not grappled, "the hook pulled the player after they let go of the rope")


func test_a_one_time_hook_point_breaks_only_after_release() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)
	fill(2, 3, 5, 3)
	var point := add_hook_point(ARENA_ORIGIN + Vector2(48, 64), 0.0, 1.0)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 10)
	shoot_at(ARENA_ORIGIN + Vector2(64, 66.5))
	await physics_frames(90)
	check(hook.is_hooked() and is_instance_valid(point) and not point.is_queued_for_deletion(),
			"the one-time hook point broke while the player hung on it")
	release("grapple")
	await physics_frames(5)
	check(not is_instance_valid(point) or point.is_queued_for_deletion(), "the one-time hook point did not break after release")


func test_freeing_the_anchor_while_hooked_releases_the_hook() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)
	fill(2, 3, 5, 3)
	var point := add_hook_point(ARENA_ORIGIN + Vector2(48, 64), 0.0)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 10)
	shoot_at(ARENA_ORIGIN + Vector2(64, 66.5))
	await physics_frames(30)
	if not check(hook.is_hooked(), "the hook point was not hooked"):
		return
	hook.get_anchor().queue_free()
	await physics_frames(3)
	check(not hook.is_hooked(), "the hook stayed attached to a freed anchor")
	check(hook.fsm.current_state.state_name == &"IDLE", "the hook is still in %s" % hook.fsm.current_state.state_name)
	check(player().fsm.current_state.state_name != &"GRAPPLING", "the player is still grappling")
	point.queue_free()


func test_a_second_shot_during_a_miss_keeps_its_own_anchor() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)
	fill(3, 9, 3, 11)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 20)
	var hand := hook.global_position
	var point := add_hook_point(hand + Vector2(-16, -300), 0.0)
	await physics_frames(3)
	shoot_at(hand + Vector2(100, 0))
	await physics_frames(2)
	var second := Shooter.new()
	second.target = hand + Vector2(0, -297.5)
	hook.add_child(second)
	var hooked := false
	for tick in 60:
		await get_tree().physics_frame
		if hook.is_hooked():
			hooked = true
			break
	check(hooked, "the fading first shot dropped the second one")
	point.queue_free()


func test_a_hook_point_vanishing_under_the_hook_lets_go() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)
	fill(2, 3, 5, 3)
	var point := add_hook_point(ARENA_ORIGIN + Vector2(48, 64), 0.0)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 10)
	shoot_at(ARENA_ORIGIN + Vector2(64, 66.5))
	await physics_frames(30)
	if not check(hook.is_hooked(), "the hook point was not hooked"):
		return
	point.queue_free()
	await physics_frames(3)
	check(not hook.is_hooked(), "the hook still holds a hook point that is gone")
	check(player().fsm.current_state.state_name != &"GRAPPLING", "the player still grapples a hook point that is gone")


func test_entering_and_leaving_the_grapple_in_one_tick_keeps_the_standing_body() -> void:
	await build_arena()
	fill(-40, 12, 40, 14)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 10)
	player().fsm.change_state_to(player().fsm.states["GRAPPLING"])
	player().fsm.change_state_to(player().fsm.states["JUMP"])
	await physics_frames(2)
	var body: CollisionShape2D = player().get_node("CollisionShape2D")
	var capsule: CollisionShape2D = player().get_node("grappleCollision")
	check(not body.disabled and capsule.disabled, "the grapple capsule stayed on (body disabled %s, capsule disabled %s)" % [body.disabled, capsule.disabled])
