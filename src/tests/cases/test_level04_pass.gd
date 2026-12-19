extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level04/Level04.tscn"
const FIRST_CHECKPOINT := Vector2(2377, -1056)
const TOP_CHECKPOINT := Vector2(2600, -2051)
const TOP_PLATFORM_ROW := -127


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
	await finish()
