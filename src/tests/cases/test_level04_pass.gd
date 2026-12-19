extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level04/Level04.tscn"
const FIRST_CHECKPOINT := Vector2(2377, -1056)
const TOP_CHECKPOINT := Vector2(2600, -2051)
const TOP_PLATFORM_ROW := -127
const PAD_ROW := -27
const RAIL_START := Vector2(3424, -672)
const FIFTH_ROPE_X := 262.3
const GOOD_RELEASE_X := 258.7


class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func _teleport(teleport_name: String) -> Area2D:
	return level.get_node("Teleports/%s" % teleport_name)


## Walks into a teleport whose gamble is fixed, so the test lands where the chosen outcome goes.
func _take(teleport_name: String, chance: float) -> void:
	var teleport := _teleport(teleport_name)
	teleport.correct_chance = chance
	await release_inputs()
	player().velocity = Vector2.ZERO
	player().teleport(teleport.global_position)
	await until(func() -> bool: return player().global_position.distance_to(teleport.global_position) > 400.0, 240)


func _lands_on_the_top_platform() -> bool:
	return await until_landed(TOP_PLATFORM_ROW, 160.5, 164.5, 240)


func test_the_lucky_second_teleport_lands_on_the_top_checkpoint() -> void:
	await begin(LEVEL)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 4 has two checkpoints")
	var checkpoint := checkpoint_near(TOP_CHECKPOINT)
	check(checkpoint.global_position.distance_to(TOP_CHECKPOINT) < 1.0, "the second checkpoint stands on the top platform")
	await _take("TeleportArea2", 1.0)
	check(await _lands_on_the_top_platform(), "the lucky second teleport drops the player on the top platform %s" % where())
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	check(level._current_checkpoint == checkpoint.get_path(), "landing there takes the checkpoint")
	await check_checkpoint_respawn(checkpoint)
	await finish()


func test_the_unlucky_third_teleport_also_lands_on_the_top_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(TOP_CHECKPOINT)
	await _take("TeleportArea3", 0.0)
	check(await _lands_on_the_top_platform(), "the unlucky third teleport drops the player on the top platform %s" % where())
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	check(level._current_checkpoint == checkpoint.get_path(), "landing there takes the checkpoint")
	await finish()


func test_a_fall_after_the_top_checkpoint_does_not_replay_the_gambles() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(TOP_CHECKPOINT)
	await _take("TeleportArea2", 1.0)
	await _lands_on_the_top_platform()
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(166.0, 1, 120)
	await until(func() -> bool: return deaths > 0, 600)
	check(deaths > 0, "running off the top platform is a fall to death")
	await wait_alive()
	deaths = 0
	check(await until_landed(TOP_PLATFORM_ROW, 160.5, 164.5, 400), "the respawn is on the top platform, not before the ropes %s" % where())
	await finish()


func test_the_first_seesaw_is_one_jump_from_the_top_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(TOP_CHECKPOINT)
	await place(Vector2(161.3 * T, checkpoint.global_position.y))
	await until(func() -> bool: return landed_on(TOP_PLATFORM_ROW), 60)
	check(await run_and_jump_at(162.3, 1, 120), "jump from the top platform %s" % where())
	var on_seesaw := func() -> bool:
		if cell().x > 169.0:
			hold(0)
		return player().is_on_floor() and cell().x > 168.0 and cell().x < 174.0 and cell().y < TOP_PLATFORM_ROW
	var landed: bool = await until(on_seesaw, 120)
	await stop(30)
	check(landed and deaths == 0, "the jump lands on the first seesaw %s" % where())
	await finish()


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()


const LUCKY_PLATFORM_ROW := -134


## Sends the player through the lucky third teleport moving at the given velocity; true once it stands again.
func _arrive_lucky(velocity: Vector2) -> bool:
	var teleport := _teleport("TeleportArea3")
	teleport.correct_chance = 1.0
	for i in 600:
		if not teleport._is_teleporting:
			break
		await physics_frames(1)
	teleport._teleport_cooldown_timer = 0.0
	await release_inputs()
	player().teleport(teleport.global_position + Vector2(-20.0, 0.0))
	player().velocity = velocity
	for i in 400:
		await physics_frames(1)
		if player().global_position.distance_to(teleport.global_position) < 200.0:
			player().velocity.x = velocity.x
		if deaths > 0:
			return false
		if player().is_on_floor() and player().global_position.distance_to(teleport.global_position) > 400.0:
			return true
	return false


func _arm_the_exit() -> Array:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)
	var reached := [false]
	exit.body_entered.connect(func(body: Node2D) -> void: reached[0] = reached[0] or body == player())
	return reached


func test_the_lucky_third_teleport_lands_on_its_platform_at_any_arrival_speed() -> void:
	await begin(LEVEL)
	for velocity: Vector2 in [Vector2(0, 0), Vector2(60, 0), Vector2(120, 0), Vector2(180, 0), Vector2(220, 0),
			Vector2(120, -200), Vector2(200, -200)]:
		var stood: bool = await _arrive_lucky(velocity)
		check(stood and landed_on(LUCKY_PLATFORM_ROW, 236.5, 243.5), "arriving at %s lands on the platform under the exit %s" % [velocity, where()])
		if deaths > 0:
			await wait_alive()
			deaths = 0
	await finish()


func test_the_exit_is_one_jump_from_the_lucky_platform() -> void:
	await begin(LEVEL)
	var reached := _arm_the_exit()
	check(await _arrive_lucky(Vector2.ZERO), "the lucky third teleport lands %s" % where())
	await stop(10)
	check(await run_and_jump_at(240.5, 1, 120), "jump from the platform %s" % where())
	check(await until(func() -> bool: return reached[0], 120), "the jump reaches the exit %s" % where())
	await place(FIRST_CHECKPOINT)
	await finish()


func _rail() -> RailHook:
	return level.get_node("Platforms/RailHook") as RailHook


func _hook() -> Node2D:
	return player().get_node("GrapplingHook")


func _held_rope_x() -> float:
	for node in get_tree().get_nodes_in_group(Rope.GROUP):
		if (node as Rope).is_held():
			return (node as Rope).global_position.x / T
	return NAN


func _land_on_the_pad_after_an_unlucky_second_teleport() -> bool:
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint_near(FIRST_CHECKPOINT).get_path(), 60)
	await _take("TeleportArea2", 0.0)
	return await until_landed(PAD_ROW, 212.5, 215.5, 300)


## Hooks the carriage waiting at the left end of its rail from the pad.
func _catch_the_carriage() -> bool:
	var rail := _rail()
	var hook := _hook()
	hook.fsm.current_state._is_button_held = true
	press("grapple")
	var shooter := Shooter.new()
	shooter.target = rail.hook_point().get_node("CollisionShape2D").global_position + Vector2(0, 2.5)
	hook.add_child(shooter)
	return await until(func() -> bool: return hook.is_hooked(), 60)


func _grab_a_rope_ahead(from_x: float, max_frames := 150) -> bool:
	for i in max_frames:
		var ahead := Rope.find_in_reach(player())
		if ahead != null and ahead.global_position.x / T > from_x + 1.0 and not player().is_attached_to_rope:
			press("attach_rope")
		else:
			release("attach_rope")
		await physics_frames(1)
		if player().is_attached_to_rope and _held_rope_x() > from_x + 1.0:
			release("attach_rope")
			return true
		if deaths > 0:
			break
	release("attach_rope")
	return false


## Rides the carriage and lets go once past release_x, then grabs whatever rope comes into reach.
func _ride_and_let_go(release_x: float) -> bool:
	if not await until(func() -> bool: return cell().x >= release_x, 600):
		return false
	release("grapple")
	return await _grab_a_rope_ahead(release_x - 30.0)


## Pumps on the held rope, jumps off on an upswing and grabs the next rope.
func _swing_to_the_next_rope() -> bool:
	var from_x := _held_rope_x()
	for i in 400:
		await physics_frames(1)
		var vx := player().velocity.x
		hold(1 if vx >= 0.0 else -1)
		if i > 20 and vx > 100.0 and player().velocity.y < -20.0:
			break
	hold(1)
	await between_ticks()
	press("jump_off_rope")
	await physics_frames(1)
	release("jump_off_rope")
	var grabbed := await _grab_a_rope_ahead(from_x)
	hold(0)
	return grabbed


func test_the_rope_chain_under_the_rail_still_leads_from_the_pad_to_the_fifth_rope() -> void:
	await begin(LEVEL)
	check(await _land_on_the_pad_after_an_unlucky_second_teleport(), "the unlucky second teleport lands on the pad under the ropes %s" % where())
	var start := Engine.get_physics_frames()
	await run_and_jump_at(214.4, 1, 60)
	var holding := await _grab_a_rope_ahead(214.0, 90)
	var hops := 0
	while holding and _held_rope_x() < FIFTH_ROPE_X - 0.5 and hops < 6:
		hops += 1
		holding = await _swing_to_the_next_rope()
	check(holding and is_equal_approx(snappedf(_held_rope_x(), 0.1), FIFTH_ROPE_X), "rope by rope the chain still reaches the fifth rope (holding %.1f after %d swings)" % [_held_rope_x(), hops])
	metric("rope_chain_seconds", snappedf(seconds_since(start), 0.01))
	check(deaths == 0 and not _rail().is_ridden(), "nobody dies and the rail is never touched (%d deaths)" % deaths)
	await finish()


func test_the_rail_over_the_bottom_ropes_drops_a_good_release_onto_the_fifth_rope() -> void:
	await begin(LEVEL)
	var rail := _rail()
	check(rail != null and rail.mode == RailHook.Mode.RIDE and rail.carriage_position().distance_to(RAIL_START) < 1.0, "a rail that waits for its rider runs over the bottom ropes")
	check(await _land_on_the_pad_after_an_unlucky_second_teleport(), "the unlucky second teleport lands on the pad under the rail %s" % where())
	var start := Engine.get_physics_frames()
	check(await _catch_the_carriage(), "a shot from the pad hooks the carriage waiting above it")
	var grabbed := await _ride_and_let_go(GOOD_RELEASE_X)
	check(grabbed and is_equal_approx(snappedf(_held_rope_x(), 0.1), FIFTH_ROPE_X), "letting go just before the fifth rope catches it, past four ropes (holding %.1f) %s" % [_held_rope_x(), where()])
	metric("rail_ride_seconds", snappedf(seconds_since(start), 0.01))
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await finish()


func test_letting_go_of_the_bottom_rail_early_or_late_falls_like_a_missed_rope() -> void:
	await begin(LEVEL)
	for release_x in [256.0, FIFTH_ROPE_X - 1.0]:
		check(await _land_on_the_pad_after_an_unlucky_second_teleport(), "on the pad %s" % where())
		check(await _catch_the_carriage(), "it hooks the carriage")
		check(not await _ride_and_let_go(release_x) and deaths > 0, "letting go at %.1f misses the fifth rope and falls to a death %s" % [release_x, where()])
		await wait_alive()
		deaths = 0
		check(player().global_position.distance_to(checkpoint_near(FIRST_CHECKPOINT).global_position) < 24.0, "the respawn is on the first checkpoint, as after any missed rope %s" % where())
		await physics_frames(2)
		check(_rail().carriage_position().distance_to(RAIL_START) < 1.0 and not _rail().is_ridden(), "the carriage is back at the left end of its rail")
	await finish()


func test_holding_on_to_the_end_of_the_bottom_rail_falls_like_a_missed_rope() -> void:
	await begin(LEVEL)
	check(await _land_on_the_pad_after_an_unlucky_second_teleport(), "on the pad %s" % where())
	check(await _catch_the_carriage(), "it hooks the carriage")
	var rail := _rail()
	check(await until(func() -> bool: return rail._distance >= rail.route_length() - 0.5, 600), "held on, the carriage runs to the far end of its rail")
	await physics_frames(60)
	check(rail.is_ridden() and rail._distance >= rail.route_length() - 0.5 and cell().x > FIFTH_ROPE_X + 2.0, "it stays there with the player hanging past the fifth rope %s" % where())
	release("grapple")
	check(not await _grab_a_rope_ahead(FIFTH_ROPE_X - 1.0, 200) and deaths > 0, "letting go there falls to a death %s" % where())
	await wait_alive()
	deaths = 0
	await physics_frames(2)
	check(_rail().carriage_position().distance_to(RAIL_START) < 1.0, "and the carriage is back above the pad")
	await finish()
