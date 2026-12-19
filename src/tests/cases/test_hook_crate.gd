extends "res://tests/hook_toy_test.gd"

const FLOOR := 192.0
const FEET := 189.0
const PLATE_SCENE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const GATE_SCENE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")
const PROJECTILE_SCENE := preload("res://nodes/projectile/Projectile.tscn")
const COST_COUNT := 10
const COST_TICKS := 120


func _arena() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)


func _floor_y() -> float:
	return ARENA_ORIGIN.y + FLOOR


func _stand(x: float) -> void:
	await reset_player(Vector2(ARENA_ORIGIN.x + x, ARENA_ORIGIN.y + FEET), 12)


func _pull(crate: HookCrate, aim := Vector2.INF) -> int:
	shoot_at(crate.global_position if aim == Vector2.INF else aim)
	return await hooked_tick(60)


func _rest(crate: HookCrate, limit := 240) -> int:
	var still := 0
	for tick in limit:
		await get_tree().physics_frame
		still = still + 1 if crate.velocity.length() < 0.5 and crate.is_on_floor() else 0
		if still >= 10:
			return tick
	return -1


func test_from_the_ground_the_hook_reels_the_crate_in() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 220, _floor_y())
	await physics_frames(3)
	await _stand(0)
	var start := player().global_position
	if not check(await _pull(crate) >= 0, "the shot did not catch the crate"):
		return
	check(hook.is_pulling(), "a hook shot from the ground does not pull")
	var moved := 0.0
	var top := 0.0
	for tick in 150:
		await get_tree().physics_frame
		moved = maxf(moved, player().global_position.distance_to(start))
		top = maxf(top, absf(crate.velocity.x))
	var gap := crate.global_position.x - HookCrate.HALF - (player().global_position.x + HookCrate.PLAYER_HALF)
	metric("player_moved_px", snappedf(moved, 0.01))
	metric("crate_top_speed", snappedf(top, 0.1))
	metric("gap_to_player_px", snappedf(gap, 0.01))
	check(moved < 2.0, "the player was dragged %.2f px while pulling from the ground" % moved)
	check(player().is_on_floor(), "the player left the floor while pulling")
	check(absf(top - crate.pull_speed) < 1.0, "the crate topped out at %.1f px/s, not its pull speed" % top)
	check(absf(gap - crate.stop_gap) < 3.0, "the crate stopped %.2f px from the player, not about %.1f" % [gap, crate.stop_gap])
	check(crate.is_on_floor() and absf(crate.velocity.x) < 1.0, "the crate is still sliding next to the player")
	check(hook.is_hooked(), "the hook let go while the button is held")
	release("grapple")
	await physics_frames(5)
	check(not hook.is_hooked() and not crate.is_pulled(), "the crate is still pulled after letting go")


func test_letting_go_mid_pull_stops_the_crate_in_a_short_slide() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 260, _floor_y())
	await physics_frames(3)
	await _stand(0)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await physics_frames(40)
	var at_release := crate.global_position.x
	var speed := absf(crate.velocity.x)
	release("grapple")
	check(await _rest(crate, 60) >= 0, "the crate did not come to rest after the hook let go")
	var slide := absf(crate.global_position.x - at_release)
	metric("slide_px_from_speed", "%.1f from %.1f px/s" % [slide, speed])
	check(slide <= speed * speed / (2.0 * crate.friction) + 3.0, "the crate slid %.1f px after letting go" % slide)


func test_in_the_air_the_crate_holds_like_a_hook_point() -> void:
	await _arena()
	fill(14, 8, 20, 8)
	var crate := add_crate(ARENA_ORIGIN.x + 240, ARENA_ORIGIN.y + 128)
	await physics_frames(20)
	var crate_at := crate.global_position
	await _stand(150)
	await between_ticks()
	press(&"move_up")
	await physics_frames(14)
	release(&"move_up")
	check(not player().is_on_floor(), "set up: the player is in the air")
	if not check(await _pull(crate, crate.global_position + Vector2(-8, 0)) >= 0, "the shot did not catch the crate from the air"):
		return
	check(not hook.is_pulling(), "a hook shot from the air pulls the crate")
	var start := hook.global_position.distance_to(grip().global_position)
	var closest := INF
	var highest := INF
	for tick in 90:
		await get_tree().physics_frame
		closest = minf(closest, hook.global_position.distance_to(grip().global_position))
		highest = minf(highest, player().global_position.y)
	metric("closest_to_bite_px", "%.1f from %.1f" % [closest, start])
	check(crate.global_position.distance_to(crate_at) < 0.01, "the crate moved while the player hung from it")
	check(hook.is_hooked(), "the hook let go of the crate while the button is held")
	check(closest < start - 20.0, "the rope did not pull the player in (closest %.1f px from %.1f)" % [closest, start])
	check(highest < crate.global_position.y - HookCrate.HALF, "the player did not swing up past the crate's top")


func test_a_crate_pulled_off_a_ledge_falls_and_keeps_coming() -> void:
	await _arena()
	fill(8, 7, 20, 11)
	var crate := add_crate(ARENA_ORIGIN.x + 160, ARENA_ORIGIN.y + 112)
	await physics_frames(20)
	await _stand(20)
	if not check(await _pull(crate, crate.global_position + Vector2(-16, -4)) >= 0, "the shot did not catch the crate on the ledge"):
		return
	var bends := 0
	var fell := false
	for tick in 300:
		await get_tree().physics_frame
		bends = maxi(bends, hook.get_bend_count())
		fell = fell or crate.global_position.y > ARENA_ORIGIN.y + 120.0
		if fell and crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.y > ARENA_ORIGIN.y + 150.0:
			break
	metric("bends_seen", bends)
	check(fell, "the crate never left the ledge")
	check(absf(crate.global_position.y - (_floor_y() - HookCrate.HALF)) < 1.0, "the crate is not down on the floor (%s)" % crate.global_position)
	var gap := crate.global_position.x - HookCrate.HALF - (player().global_position.x + HookCrate.PLAYER_HALF)
	check(gap >= 0.0 and gap < 8.0, "the crate did not end next to the player (gap %.1f px)" % gap)


func test_a_crate_holds_a_plate_down_and_keeps_a_gate_open() -> void:
	await _arena()
	var plate: SwitchPlate = PLATE_SCENE.instantiate()
	plate.channel = "crate"
	level.add_child(plate)
	plate.global_position = Vector2(ARENA_ORIGIN.x + 120, _floor_y())
	var gate: SwitchBarrier = GATE_SCENE.instantiate()
	gate.channel = "crate"
	gate.tiles = 3
	level.add_child(gate)
	gate.global_position = ARENA_ORIGIN + Vector2(320, 144)
	var crate := add_crate(ARENA_ORIGIN.x + 260, _floor_y())
	await physics_frames(10)
	check(not plate.is_on(), "set up: the plate starts up")
	await _stand(120 - HookCrate.HALF - HookCrate.PLAYER_HALF - crate.stop_gap)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await _rest(crate, 200)
	release("grapple")
	await physics_frames(30)
	metric("crate_x_over_plate", snappedf(crate.global_position.x - plate.global_position.x, 0.1))
	check(plate.is_on(), "the crate does not hold the plate down (crate at %.1f, plate at %.1f)" % [crate.global_position.x, plate.global_position.x])
	check(gate.length_px() == 0.0, "the gate did not open for the crate (closed length %.1f)" % gate.length_px())
	player().die()
	await _alive()
	await physics_frames(40)
	check(not plate.is_on(), "the plate stayed down after the crate went home")


func _jump_toward(direction: StringName, hold: int, steer: int) -> void:
	await between_ticks()
	press(direction)
	press(&"move_up")
	await physics_frames(hold)
	release(&"move_up")
	await physics_frames(steer)
	release(direction)
	for tick in 90:
		await get_tree().physics_frame
		if player().is_on_floor():
			return


func test_a_crate_is_a_step_up() -> void:
	await _arena()
	fill(16, 6, 30, 11)
	var crate := add_crate(ARENA_ORIGIN.x + 40, _floor_y())
	await physics_frames(10)
	await _stand(240)
	await _jump_toward(&"move_right", 30, 30)
	check(player().global_position.y > ARENA_ORIGIN.y + 150.0, "set up: the ledge can be reached from the floor")
	await _stand(248)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await _rest(crate, 200)
	release("grapple")
	await physics_frames(5)
	metric("crate_right_edge_to_wall_px", snappedf(256.0 - (crate.global_position.x - ARENA_ORIGIN.x + HookCrate.HALF), 0.1))
	await _jump_toward(&"move_left", 10, 6)
	var on_crate := player().is_on_floor() and player().global_position.y < crate.global_position.y
	check(on_crate, "the player did not get onto the crate (feet at %.1f)" % (player().global_position.y - ARENA_ORIGIN.y))
	await _jump_toward(&"move_right", 30, 40)
	metric("feet_y", snappedf(player().global_position.y - ARENA_ORIGIN.y, 0.1))
	check(player().is_on_floor() and player().global_position.y < ARENA_ORIGIN.y + 100.0,
			"the crate did not lift the player onto the ledge (feet at %.1f)" % (player().global_position.y - ARENA_ORIGIN.y))


func test_a_crate_stops_a_shot() -> void:
	await _arena()
	add_crate(ARENA_ORIGIN.x + 80, _floor_y())
	await physics_frames(10)
	await _stand(0)
	var shot: Projectile = PROJECTILE_SCENE.instantiate()
	level.add_child(shot)
	shot.global_position = ARENA_ORIGIN + Vector2(260, 172)
	shot.launch(player().global_position + Vector2(0, -14), shot.global_position)
	var knocked := false
	for tick in 120:
		await get_tree().physics_frame
		knocked = knocked or player()._is_in_knockback
		if not is_instance_valid(shot):
			break
	check(not is_instance_valid(shot), "the shot is still flying")
	check(not knocked, "the shot passed the crate and hit the player")


func test_death_sends_the_crate_home() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 220, _floor_y())
	await physics_frames(10)
	var home := crate.home
	await _stand(0)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await physics_frames(30)
	check(crate.global_position.distance_to(home) > 20.0, "set up: the crate moved")
	player().die()
	check(crate.global_position == home and crate.velocity == Vector2.ZERO, "the crate did not go home on death")
	check(not crate.is_pulled() and not hook.is_hooked(), "the crate is still pulled after death")
	await _alive()
	await physics_frames(20)
	check(crate.global_position.distance_to(home) < 0.2, "the crate did not stay home after the respawn")
	await _stand(0)
	check(await _pull(crate) >= 0, "the crate cannot be caught after a respawn")


func test_a_checkpoint_keeps_a_resting_crate_where_it_is() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 220, _floor_y())
	await physics_frames(10)
	var home := crate.home
	await _stand(0)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await physics_frames(20)
	crate.take_snapshot()
	check(crate.home == home, "a crate on the move took the checkpoint")
	await _rest(crate)
	release("grapple")
	await physics_frames(10)
	var placed := crate.global_position
	crate.take_snapshot()
	player().die()
	await _alive()
	await physics_frames(10)
	check(crate.global_position.distance_to(placed) < 0.01, "the crate left the place it had at the checkpoint (%s, kept %s)" % [crate.global_position, placed])


func test_a_crate_lost_below_the_level_comes_home() -> void:
	await _arena()
	fill(-2, 12, 2, 14, false)
	level.respawn_height = ARENA_ORIGIN.y + 400.0
	var crate := add_crate(ARENA_ORIGIN.x + 120, _floor_y())
	check_near(crate.fall_limit(), level.respawn_height + HookCrate.FALL_MARGIN, 0.01, "the crate did not take the fall limit of its own level")
	await physics_frames(10)
	var home := crate.home
	crate.global_position = ARENA_ORIGIN + Vector2(0, 230)
	var back := -1
	for tick in 180:
		await get_tree().physics_frame
		if crate.global_position == home:
			back = tick
			break
	check(back >= 0, "the crate that fell out of the level did not come home")


func test_a_falling_crate_rests_on_the_player_and_never_crushes() -> void:
	await _arena()
	await _stand(0)
	var crate := add_crate(player().global_position.x, ARENA_ORIGIN.y + 60)
	await physics_frames(90)
	var low := INF
	var high := -INF
	for tick in 30:
		await get_tree().physics_frame
		low = minf(low, crate.global_position.y)
		high = maxf(high, crate.global_position.y)
	check(high - low < 0.01, "the crate jitters on the player's head (%.3f px)" % (high - low))
	check(not player().is_dead, "the crate killed the player")
	check(crate.global_position.y < player().global_position.y - 28.0 - HookCrate.HALF + 2.0, "the crate sank into the player (%s vs %s)" % [crate.global_position, player().global_position])
	await between_ticks()
	press(&"move_right")
	await physics_frames(40)
	release(&"move_right")
	await physics_frames(40)
	check(player().global_position.x > crate.global_position.x + HookCrate.HALF, "the player could not walk out from under the crate")
	check(crate.is_on_floor() and absf(crate.global_position.y - (_floor_y() - HookCrate.HALF)) < 1.0, "the crate did not drop to the floor after the player left")


func test_the_hook_catches_a_crate_at_full_reach() -> void:
	await _arena()
	var reach: float = hook.get_node("Aim").get_reach()
	for case in [[-4.0, true], [8.0, false]]:
		var crate := add_crate(ARENA_ORIGIN.x + 40 + reach + float(case[0]) + HookCrate.HALF, _floor_y())
		await physics_frames(5)
		await _stand(40)
		var face := Vector2(crate.global_position.x - HookCrate.HALF, hook.global_position.y)
		var tick := await _pull(crate, face + Vector2(4, 0))
		check((tick >= 0) == case[1], "crate face %.1f px from the hand (reach %.1f): caught %s" % [face.distance_to(hook.global_position), reach, tick >= 0])
		await reset_player(Vector2(ARENA_ORIGIN.x, ARENA_ORIGIN.y + FEET), 1)
		crate.queue_free()
		await physics_frames(2)


func test_the_aim_lights_a_crate() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 200, _floor_y())
	await physics_frames(5)
	await _stand(0)
	var aim: HookAim = hook.get_node("Aim")
	aim.set_physics_process(false)
	aim.aim_from(hook.global_position, crate.global_position)
	check(crate.get_aim() == HookPoint.Aim.LOCKED, "aiming at the crate does not light it")
	await physics_frames(10)
	check(crate.get_node("Lock").visible, "the lock corners are not shown on the crate")
	check(not crate.is_processing(), "the crate reticle kept processing after settling")
	aim.aim_from(hook.global_position, hook.global_position + Vector2(0, -300))
	check(crate.get_aim() == HookPoint.Aim.NONE, "the crate stays lit after aiming away")
	aim.set_physics_process(true)


func test_losing_the_floor_mid_pull_turns_it_into_a_hang() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 200, _floor_y())
	await physics_frames(5)
	await _stand(0)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await physics_frames(10)
	check(hook.is_pulling(), "set up: pulling from the ground")
	fill(-3, 12, 3, 14, false)
	var hung := false
	for tick in 40:
		await get_tree().physics_frame
		hung = hung or not hook.is_pulling()
	check(hung, "the pull did not turn into a hang when the floor went away")
	check(not player().is_dead, "set up: the player is alive")


func test_ten_crates_cost_little() -> void:
	await _arena()
	var crates: Array[HookCrate] = []
	for i in COST_COUNT:
		crates.append(add_crate(ARENA_ORIGIN.x - 400 + i * 60, _floor_y()))
	await physics_frames(20)
	var started := Time.get_ticks_usec()
	for tick in COST_TICKS:
		for crate in crates:
			crate._physics_process(1.0 / 60.0)
	var resting_usec := float(Time.get_ticks_usec() - started) / COST_TICKS
	for crate in crates:
		crate.velocity.x = 120.0
	started = Time.get_ticks_usec()
	for tick in 20:
		for crate in crates:
			crate.velocity.x = 120.0
			crate._physics_process(1.0 / 60.0)
	var sliding_usec := float(Time.get_ticks_usec() - started) / 20.0
	metric("ten_resting_crates_usec_per_tick", snappedf(resting_usec, 0.1))
	metric("ten_sliding_crates_usec_per_tick", snappedf(sliding_usec, 0.1))
	check(resting_usec < 600.0 and sliding_usec < 900.0, "ten crates cost %.1f us resting, %.1f us sliding" % [resting_usec, sliding_usec])


func _alive() -> void:
	for tick in 300:
		await get_tree().physics_frame
		if not player().is_dead and player().is_physics_processing() and GameManager.is_player_input_enabled():
			break
	await physics_frames(5)
