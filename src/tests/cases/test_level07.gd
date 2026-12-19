extends "res://tests/routes/level07_route.gd"
## Level 7 "Works": the route clears it, then each room on its own and the rules the rooms keep.

const ROOMS := ["step", "weigh-in", "ferry", "shrine", "two at once", "relay", "fuse", "shaft", "pen and climb out"]


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()



func test_leg_0_step_alone() -> void:
	await check_leg_alone(0)


func test_leg_1_weigh_in_alone() -> void:
	await check_leg_alone(1)


func test_leg_2_ferry_alone() -> void:
	await check_leg_alone(2)


func test_leg_3_shrine_alone() -> void:
	await check_leg_alone(3)


func test_leg_4_two_at_once_alone() -> void:
	await check_leg_alone(4)


func test_leg_5_relay_alone() -> void:
	await check_leg_alone(5)


func test_leg_6_fuse_alone() -> void:
	await check_leg_alone(6)


func test_leg_7_shaft_alone() -> void:
	await check_leg_alone(7)


func test_leg_8_pen_and_climb_out_alone() -> void:
	await check_leg_alone(8)


func test_r1_step_the_dazed_ram_is_a_step() -> void:
	await begin()
	var started := Engine.get_physics_frames()
	check(await play_step(), "the step room is played through: %s" % failure)
	check(deaths == 0, "no deaths in the step room (%d)" % deaths)
	metric("r1_step_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r1_stun_slack_ticks", step_slack)


func test_r2_weigh_in_the_ram_holds_the_door() -> void:
	await begin()
	await respawn_at(1)
	var started := Engine.get_physics_frames()
	check(await play_weigh_in(), "the weigh-in is played through: %s" % failure)
	check(deaths == 0, "no deaths in the weigh-in (%d)" % deaths)
	metric("r2_weigh_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r2_door_margin_ticks", door_margin)


func test_r3_ferry_ride_under_the_crushers() -> void:
	await begin()
	await respawn_at(2)
	var started := Engine.get_physics_frames()
	check(await play_ferry(), "the ferry is played through: %s" % failure)
	check(deaths == 0, "no deaths in the ferry (%d)" % deaths)
	metric("r3_ferry_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r3_crusher_margin_ticks", ferry_margin)


func test_r4_shrine_the_echo_holds_the_door() -> void:
	await begin()
	await respawn_at(3)
	var started := Engine.get_physics_frames()
	check(await play_shrine(), "the shrine is played through: %s" % failure)
	check(deaths == 0, "no deaths in the shrine (%d)" % deaths)
	metric("r4_shrine_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r4_door_margin_ticks", door_margin)


func test_r5_two_at_once_the_echo_is_the_second_pair_of_feet() -> void:
	await begin()
	await respawn_at(4)
	var started := Engine.get_physics_frames()
	check(await play_two_at_once(), "two at once is played through: %s" % failure)
	check(deaths == 0, "no deaths in two at once (%d)" % deaths)
	metric("r5_pair_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r5_door_margin_ticks", door_margin)


func test_r6_relay_ride_through_the_gate_your_echo_holds() -> void:
	await begin()
	await respawn_at(5)
	var started := Engine.get_physics_frames()
	check(await play_relay(), "the relay is played through: %s" % failure)
	check(deaths == 0, "no deaths in the relay (%d)" % deaths)
	metric("r6_relay_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r6_gate_early_ticks", gate_early)
	metric("r6_gate_late_ticks", gate_late)


func test_r7_fuse_the_bomber_opens_the_target() -> void:
	await begin()
	await respawn_at(6)
	var started := Engine.get_physics_frames()
	check(await play_fuse(), "the fuse is played through: %s" % failure)
	check(deaths == 0, "no deaths in the fuse (%d)" % deaths)
	metric("r7_fuse_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r7_door_margin_ticks", door_margin)


func test_r8_surface_get_the_ram_off_the_switch_and_climb_out() -> void:
	await begin()
	await respawn_at(7)
	var started := Engine.get_physics_frames()
	check(await play_shaft(), "the shaft is climbed: %s" % failure)
	check(await play_pen(), "the pen is played through: %s" % failure)
	var slack := stun_slack
	check(await play_surface(), "the climb out is made ahead of the echo: %s" % failure)
	hold(1)
	check(await until(func() -> bool: return level.is_completed(), 200), "the exit is reached %s" % where())
	forget_ghost()
	await SceneChanger.scene_loaded
	check(is_finite(echo_gap), "the echo was live behind the player on the climb")
	check(deaths == 0, "no deaths on the way out (%d)" % deaths)
	metric("r8_surface_seconds", snappedf(seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r8_stun_slack_ticks", slack)
	metric("r8_echo_gap_px", snappedf(echo_gap, 0.1))


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the root is a LevelManager")
	check(level.level_name == "Level 07", "level name (got '%s')" % level.level_name)
	var exit: Node = level.get_node_or_null("LevelDoneArea")
	check(exit != null, "it has an exit")
	check(checkpoints().size() == leg_count() - 1, "%d checkpoints" % (leg_count() - 1))
	for i in range(1, leg_count()):
		var flag := start_of(i)
		check(flag != null and (flag.global_position + flag.pole_base_offset()).distance_to(leg_from(i) * T) < 12.0, "checkpoint %d is where the route expects it" % i)
	var background: Node = level.get_node("Background")
	check(background.scenery == background.Scenery.FOUNDRY, "a foundry lies behind the level")
	check(background.zone_scenery == background.Scenery.NIGHT and background.zone_rect.has_area(), "a window of night sky lies over the exit")
	check(background.zone_rect.has_point(exit.global_position + Vector2(0.0, -4.0 * T)), "the sky window opens just above the exit")
	check(not background.zone_rect.has_point(start_of(leg_count() - 1).global_position), "the pen below the surface keeps the cave")
	check(all_of("Ram").size() == 5, "five rams (%d)" % all_of("Ram").size())
	check(get_tree().get_nodes_in_group(&"echo_shrines").size() == 4, "four echo shrines")
	check(bomber() != null, "one bomber")
	check(target_of("fuse") != null and target_of("fuse").mode == 2, "a timed target")
	check(gate_of("pair").logic == 1, "the two-plate door needs both plates")
	check(gate_of("sun").invert, "the last door opens when its plate is empty")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await begin()
	for i in range(1, leg_count()):
		await respawn_at(i)
		var spot := player().global_position
		await physics_frames(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [i, deaths])
		check(player().global_position.distance_to(spot) < 8.0, "nothing moves the player off checkpoint %d" % i)


func test_every_room_is_put_back_by_a_death_and_plays_again() -> void:
	await begin()
	for i in range(1, leg_count()):
		await respawn_at(i)
		var before := state()
		if not check(await play_room(i), "checkpoint %d: the room is played: %s" % [i, failure]):
			break
		await respawn_at(i)
		same_state(before, state(), "checkpoint %d" % i)
		check(await play_room(i), "checkpoint %d: the room plays again after a death: %s" % [i, failure])
		check(deaths == 0, "checkpoint %d: no deaths (%d)" % [i, deaths])
		await respawn_at(i)


func test_softlock_a_wasted_bomb_is_undone_by_the_spikes() -> void:
	await begin()
	await respawn_at(6)
	var target := target_of("fuse")
	await run_and_jump_at(206.0)
	await until_landed(42, 208.0, 214.0, 90)
	await settle_at(213.7)
	check(await until(func() -> bool: return bomber() == null, 400), "the bomber blows up beside the player, away from the target")
	check(not target.is_on() and gate_gap(gate_of("fuse")) < 1.0, "the wasted blast leaves the timed door shut")
	await until(func() -> bool: return player().is_on_floor() and not player()._is_in_knockback, 120)
	await run_and_jump_at(206.0, 1, 120)
	hold(1)
	await until(func() -> bool: return false, 200)
	check(deaths == 1, "the spikes in the first pit are a way to start the room again %s" % where())
	await wait_for_the_respawn()
	deaths = 0
	check(bomber() != null and not target.is_on(), "the bomber and the bricked target are back")
	check(start_of(6).is_latest(), "the respawn is at the fuse checkpoint")
	check(await play_fuse(), "the fuse is played after the reset: %s" % failure)


func ready_ram(near: Vector2) -> Ram:
	for i in 300:
		if not level.is_respawning() and ram_near(near) != null:
			break
		await physics_frames(1)
	return ram_near(near)


func test_softlock_a_missed_daze_in_the_pen_comes_round_again() -> void:
	await begin()
	await respawn_at(8)
	var ram := await ready_ram(Vector2(222, 30))
	var door := gate_of("sun")
	await settle_at(231.95)
	await inch(func() -> bool: return not player().is_on_floor(), 160, -1)
	await until_landed(31, 230.0, 232.5, 90)
	check(await jump_the_charge(ram), "the first charge is jumped")
	check(await until(func() -> bool: return ram.is_stunned(), 120), "the ram dazes itself on the far wall")
	await until_landed(31, 220.0, 241.0, 90)
	await settle_at(214.5, 300)
	check(await jump_the_charge(ram, 100.0, 600), "the charge toward the block is jumped")
	check(await until(func() -> bool: return ram.is_stunned(), 120), "the ram dazes itself on the block")
	await until_landed(31, 211.0, 220.0, 90)
	await settle_at(224.5, 300)
	check(await until(func() -> bool: return ram.state_name() == "WINDUP", 400), "left alone, the ram wakes and goes for the player again (%s)" % ram.state_name())
	check(await jump_the_charge(ram, 100.0, 120), "its charge away from the block is jumped")
	check(await until(func() -> bool: return ram.is_stunned(), 200), "it dazes itself on the far wall again")
	await until_landed(31, 211.0, 241.0, 90)
	await settle_at(214.5, 300)
	check(await jump_the_charge(ram, 100.0, 900), "it comes back and charges toward the block again")
	check(await until(func() -> bool: return ram.is_stunned(), 120), "it dazes itself on the block again")
	await until_landed(31, 211.0, 220.0, 90)
	check(await climb_the_ram(ram, -1, 26, 206.0, 210.0), "this time the dazed ram is climbed onto the block")
	check(gate_gap(door) >= 32.0, "the door is open (gap %.0f)" % gate_gap(door))
	check(deaths == 0, "no deaths (%d)" % deaths)


func test_softlock_a_rider_stranded_at_the_closed_relay_gate_is_caught_by_the_echo() -> void:
	await begin()
	await respawn_at(5)
	var ram := await ready_ram(Vector2(166, 43))
	await run_to(159.3)
	hold(0)
	check(await until_landed(44, 159.0, 165.0, 90), "into the hall %s" % where())
	await settle_at(164.5)
	await physics_frames(ticks(0.3))
	check(await hop_onto(ram, 32.0), "onto the ram %s" % where())
	await stop(4)
	check(await provoke_and_ride(ram), "the ram charges with the rider")
	check(await until(func() -> bool: return ram.is_stunned(), 200), "the ram crashes into the shut gate")
	check(ram.global_position.x < 190.0 * T, "the ram stops in front of the gate %s" % (ram.global_position / T).snapped(Vector2(0.1, 0.1)))
	check(not await until(func() -> bool: return false, 600) and deaths == 1, "the echo catches the stranded rider")
	await wait_for_the_respawn()
	deaths = 0
	check(start_of(5).is_latest(), "the respawn is at the relay checkpoint")
	var home_ram := await ready_ram(Vector2(166, 43))
	check(home_ram.state_name() == "IDLE" and home_ram.global_position.distance_to(home_ram.home) < 4.0, "the ram is back at home")
	check(await play_relay(), "the relay is played after the reset: %s" % failure)


## each room five times, idling up to 97 ticks after the respawn first so moving things meet the player at other phases
func test_every_room_plays_from_a_late_start() -> void:
	var offsets := [0, 17, 41, 67, 97]
	var least := ""
	var least_passed := offsets.size() + 1
	for i in ROOMS.size():
		var passed := 0
		for run in offsets.size():
			if i == 0 or run == 0:
				await begin()
			if i > 0:
				await respawn_at(i)
			await physics_frames(offsets[run])
			var played := await play_room(i)
			if check(played and deaths == 0, "%s after %d idle ticks: %s" % [ROOMS[i], offsets[run], failure]):
				passed += 1
			await release_inputs()
		metric("late_start_%s" % ROOMS[i].replace(" ", "_"), "%d/%d" % [passed, offsets.size()])
		if passed < least_passed:
			least_passed = passed
			least = ROOMS[i]
	metric("least_reliable_room", "%s %d/%d" % ["every room" if least_passed == offsets.size() else least, least_passed, offsets.size()])


func play_room(index: int) -> bool:
	match index:
		0:
			return await play_step()
		1:
			return await play_weigh_in()
		2:
			return await play_ferry()
		3:
			return await play_shrine()
		4:
			return await play_two_at_once()
		5:
			return await play_relay()
		6:
			return await play_fuse()
		7:
			return await play_shaft()
	return await play_pen() and await play_surface()


## everything a death must put back: rams, gates, plates, targets, the bomber, cracked blocks and echoes
func state() -> Dictionary:
	var found := {}
	for ram: Ram in all_of("Ram"):
		found["ram %s" % (ram.home / T).round()] = "%s %s" % [(ram.global_position / 4.0).round(), ram.state_name()]
	for node: SwitchBarrier in get_tree().get_nodes_in_group("switch_driven").filter(func(n: Node) -> bool: return n is SwitchBarrier and level.is_ancestor_of(n)):
		found["gate %s" % node.channel] = node.length_px()
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if level.is_ancestor_of(node):
			found["%s %s %s" % [node.get_class(), node.channel, (node.global_position / T).floor()]] = node.is_on()
	found["bombers"] = all_of("Assasin").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	found["cracked blocks"] = level.get_node("Blocks").get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	var director: EchoDirector = level.get_meta(EchoDirector.META) if level.has_meta(EchoDirector.META) else null
	found["echoes"] = director.echoes().size() if director != null else 0
	for shrine: EchoShrine in get_tree().get_nodes_in_group(&"echo_shrines"):
		found["shrine %s" % shrine.tag] = shrine.phase
	return found


func same_state(before: Dictionary, after: Dictionary, label: String) -> bool:
	var same := true
	for key: String in before:
		if not after.has(key) or str(after[key]) != str(before[key]):
			same = check(false, "%s: %s is %s again after a death (got %s)" % [label, key, before[key], after.get(key, "nothing")]) and same
	for key: String in after:
		if not before.has(key):
			same = check(false, "%s: %s appears after a death" % [label, key]) and same
	return same
