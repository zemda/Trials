extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level02/Level02.tscn"
const FIRST_CHECKPOINT := Vector2(2660, -900)
const TOWER_CHECKPOINT := Vector2(4168, -835)
const SPRING := Vector2(3144, -352)
const FLOOR_ROW := -22
const PLATFORM_ROW := -28
const CHIMNEY_TOP_ROW := -51


func _spring() -> Spring:
	for spring: Spring in level.get_node("Springs").get_children():
		if spring.global_position.distance_to(SPRING) < 1.0:
			return spring
	return null


## Wall-jumps up the chimney between the dashed walls and steps right onto the block under the seesaw.
func _climb_the_chimney() -> bool:
	var dir := 1
	await between_ticks()
	press("move_up")
	hold(dir)
	await physics_frames(2)
	for i in 1200:
		await physics_frames(1)
		if deaths > 0:
			return false
		if cell().y < CHIMNEY_TOP_ROW - 0.6:
			hold(1)
		elif player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			if normal != 0:
				release("move_left")
				release("move_right")
				await between_ticks()
				dir = normal
				press("move_up")
				hold(dir)
		if landed_on(CHIMNEY_TOP_ROW, 215.0, 219.0):
			await stop()
			return true
	return false


func test_the_floor_spring_throws_you_onto_the_chimney_platform() -> void:
	await begin(LEVEL)
	check(_spring() != null and is_equal_approx(_spring().launch_speed, 560.0) and not _spring().keep_sideways_speed, "a straight-up spring stands on the floor left of the low platform")
	await place(Vector2(191.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	check(landed_on(FLOOR_ROW, 189.5, 197.0), "the player stands on the floor between the spikes and the spring %s" % where())
	hold(1)
	var rose := await until(func() -> bool: return cell().y < PLATFORM_ROW - 1.0, 120)
	check(rose, "the spring throws the player above the low platform %s" % where())
	var landed := await until_landed(PLATFORM_ROW, 198.0, 212.9, 180)
	await stop()
	check(landed, "the player lands on the low platform %s" % where())
	check(deaths == 0, "nobody dies on the way up (%d)" % deaths)
	await finish()


## Most fallers land under the platform and walk left into the spring; it throws them straight up, so steering right still lands.
func test_walking_into_the_spring_from_the_right_still_reaches_the_platform() -> void:
	await begin(LEVEL)
	await place(Vector2(205.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	hold(-1)
	check(await until(func() -> bool: return player().velocity.y < -300.0, 120), "walking left reaches the spring %s" % where())
	hold(1)
	var landed := await until_landed(PLATFORM_ROW, 198.0, 212.9, 180)
	await stop()
	check(landed, "steering right after the launch lands on the low platform %s" % where())
	check(deaths == 0, "nobody dies on the way up (%d)" % deaths)
	await finish()


func test_letting_go_over_the_spring_bounces_again() -> void:
	await begin(LEVEL)
	await place(Vector2(205.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	hold(-1)
	await until(func() -> bool: return player().velocity.y < -300.0, 120)
	await stop()
	var launches := 0
	var rising := true
	for i in 300:
		await physics_frames(1)
		if player().velocity.y < -300.0 and not rising:
			launches += 1
		rising = player().velocity.y < 0.0
	check(launches >= 1 and deaths == 0, "with no input the player falls back onto the spring and is thrown up again (%d relaunches, %d deaths)" % [launches, deaths])
	await finish()


func test_the_chimney_leads_back_up_to_the_seesaw() -> void:
	await begin(LEVEL)
	await place(Vector2(212.4 * T, PLATFORM_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	check(await _climb_the_chimney(), "wall jumps up the chimney reach the block under the seesaw %s" % where())
	check(deaths == 0, "nobody dies in the chimney (%d)" % deaths)
	await finish()


func test_the_spike_strip_keeps_the_spring_off_the_first_pass() -> void:
	await begin(LEVEL)
	await place(Vector2(160.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	await run_and_jump_at(172.9, 1, 300)
	hold(1)
	await until(func() -> bool: return deaths > 0 or cell().x > 189.5, 240)
	check(deaths > 0, "a full running jump from the left cannot clear the sixteen-tile spike strip %s" % where())
	await finish()


func _walk_into_the_tower() -> bool:
	await place(Vector2(255.5 * T, -47.0 * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	hold(1)
	var climbed := await until(func() -> bool: return landed_on(CHIMNEY_TOP_ROW, 259.5, 262.9), 120)
	await stop(20)
	return check(climbed and landed_on(CHIMNEY_TOP_ROW, 259.0, 263.5), "the player walks up the steps inside the tower entrance %s" % where())


func test_the_tower_entrance_holds_a_checkpoint() -> void:
	await begin(LEVEL)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 2 has two checkpoints")
	var checkpoint := checkpoint_near(TOWER_CHECKPOINT)
	check(checkpoint.global_position.distance_to(TOWER_CHECKPOINT) < 1.0, "the second checkpoint stands inside the tower entrance")
	if await _walk_into_the_tower():
		await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
		check(level._current_checkpoint == checkpoint.get_path(), "stepping onto the mound inside the tower takes the checkpoint")
		await check_checkpoint_respawn(checkpoint)
	await finish()


func test_a_death_on_the_tower_spikes_restarts_the_tower() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(TOWER_CHECKPOINT)
	if not await _walk_into_the_tower():
		await finish()
		return
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(280.5, 1, 400)
	await until(func() -> bool: return deaths > 0, 120)
	check(deaths > 0, "the floor spikes under the moving platforms kill")
	await wait_alive()
	check(player().global_position.distance_to(checkpoint.global_position) < 24.0, "the respawn is inside the tower, not before the chains %s" % where())
	await finish()


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()
