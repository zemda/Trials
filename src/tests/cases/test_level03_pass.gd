extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level03/Level03.tscn"
const FIRST_CHECKPOINT := Vector2(1944, -1012)
const MEETING_CHECKPOINT := Vector2(2712, -595)
const MEETING_ROW := -36
const RAIL_START := Vector2(2000, -1000)
const GOOD_RELEASE_X := 163.6
const RESPAWN_X := 121.5
const TELEPORT_JUMP_X := 122.6


class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func _rail() -> RailHook:
	return level.get_node("Platforms/RailHook") as RailHook


func _hook() -> Node2D:
	return player().get_node("GrapplingHook")


func _teleport() -> Area2D:
	return level.get_node("Teleports/TeleportArea")


func _respawn_on_the_first_checkpoint() -> void:
	var first := checkpoint_near(FIRST_CHECKPOINT)
	if level._current_checkpoint != first.get_path():
		await place(FIRST_CHECKPOINT)
		await until(func() -> bool: return level._current_checkpoint == first.get_path(), 60)
	await die_and_respawn()
	await until(func() -> bool: return player().is_on_floor(), 60)


## same ray a click on the strap fires
func _shoot_the_carriage() -> bool:
	var hook := _hook()
	hook.fsm.current_state._is_button_held = true
	press("grapple")
	var shooter := Shooter.new()
	shooter.target = _rail().hook_point().get_node("CollisionShape2D").global_position + Vector2(0, 2.5)
	hook.add_child(shooter)
	for i in 60:
		await physics_frames(1)
		if hook.is_hooked():
			return true
	return false


func _lands_on_the_meeting_block() -> bool:
	return await until_landed(MEETING_ROW, 167.5, 172.0, 240)


func _on_the_meeting_block() -> bool:
	return player().is_on_floor() and cell().y > MEETING_ROW - 0.25 and cell().y < MEETING_ROW + 1.25 and cell().x > 167.5 and cell().x < 175.0


func _jump_into_the_teleport(chance: float) -> bool:
	_teleport().correct_chance = chance
	await run_and_jump_at(TELEPORT_JUMP_X, 1, 120)
	var entered := await until(func() -> bool: return _teleport()._is_teleporting, 90)
	hold(0)
	return entered


## -1 died, -2 never hooked, else ticks from the shot to the landing
func _ride(release_x: float, touched_teleport: Array) -> int:
	var start := Engine.get_physics_frames()
	if not await _shoot_the_carriage():
		return -2
	for i in 600:
		await physics_frames(1)
		touched_teleport[0] = touched_teleport[0] or _teleport()._is_teleporting
		if cell().x >= release_x or (_rail().carriage_position().distance_to(RAIL_START + _rail().points[1]) < 1.0 and i > 30):
			break
	release("grapple")
	for i in 400:
		await physics_frames(1)
		touched_teleport[0] = touched_teleport[0] or _teleport()._is_teleporting
		if deaths > 0:
			return -1
		if player().is_on_floor():
			break
	return Engine.get_physics_frames() - start


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 3 has two checkpoints")
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()


func test_a_lucky_jump_into_the_teleport_lands_on_the_second_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	check(checkpoint.global_position.distance_to(MEETING_CHECKPOINT) < 1.0, "the second checkpoint stands on the block where both teleport outcomes meet")
	await _respawn_on_the_first_checkpoint()
	var start := Engine.get_physics_frames()
	check(await _jump_into_the_teleport(1.0), "a running jump off the checkpoint block reaches the teleport %s" % where())
	check(await _lands_on_the_meeting_block(), "the lucky teleport drops the player on the stepped block %s" % where())
	metric("lucky_teleport_seconds", snappedf(seconds_since(start), 0.01))
	check(not _rail().is_ridden() and _rail().carriage_position().distance_to(RAIL_START) < 1.0, "the rail stays put")
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	check(level._current_checkpoint == checkpoint.get_path(), "landing there takes the checkpoint")
	await check_checkpoint_respawn(checkpoint)
	await finish()


func test_an_unlucky_jump_into_the_teleport_lands_short_of_the_second_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	await _respawn_on_the_first_checkpoint()
	check(await _jump_into_the_teleport(0.0), "a running jump off the checkpoint block reaches the teleport %s" % where())
	check(await until(func() -> bool: return player().is_on_floor() and cell().x < 135.0, 240), "the unlucky teleport drops the player on the low crumbling platforms %s" % where())
	await physics_frames(30)
	check(level._current_checkpoint != checkpoint.get_path(), "the unlucky landing does not take the second checkpoint")
	await finish()


func test_a_fall_after_the_second_checkpoint_skips_the_gamble() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	await _respawn_on_the_first_checkpoint()
	await _jump_into_the_teleport(1.0)
	await _lands_on_the_meeting_block()
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(175.0, 1, 120)
	await until(func() -> bool: return deaths > 0, 600)
	check(deaths > 0, "running off the stepped block ends in a death")
	await wait_alive()
	deaths = 0
	check(await _lands_on_the_meeting_block(), "the respawn is on the stepped block, past the teleport %s" % where())
	await finish()


func test_the_carriage_hooks_from_the_checkpoint_block_without_touching_the_teleport() -> void:
	await begin(LEVEL)
	var rail := _rail()
	check(rail != null and rail.mode == RailHook.Mode.RIDE and rail.carriage_position().distance_to(RAIL_START) < 1.0, "a ride rail waits on the ledge right of the first checkpoint")
	var missed: Array[String] = []
	for walk in [0.0, -0.7, 0.7]:
		await _respawn_on_the_first_checkpoint()
		if walk != 0.0:
			await run_to(RESPAWN_X + walk, 1 if walk > 0.0 else -1, 60)
			await stop(10)
		var from := cell()
		var touched := false
		if not await _shoot_the_carriage():
			missed.append("standing at %.1f" % from.x)
		for i in 30:
			await physics_frames(1)
			touched = touched or _teleport()._is_teleporting
		check(not touched, "riding off from %.1f stays clear of the teleport" % from.x)
		await release_inputs()
	for delay in [0, 12]:
		await _respawn_on_the_first_checkpoint()
		hold(1)
		await until(func() -> bool: return not player().is_on_floor(), 90)
		hold(0)
		await physics_frames(delay)
		var from := cell()
		if not await _shoot_the_carriage():
			missed.append("falling off the edge at %.1f" % from.x)
		await release_inputs()
	check(missed.is_empty(), "a shot at the carriage hooks it: missed " + ", ".join(missed))
	await finish()


func test_the_rail_lands_a_good_release_on_the_second_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	await _respawn_on_the_first_checkpoint()
	var touched := [false]
	var took := await _ride(GOOD_RELEASE_X, touched)
	check(took > 0 and _on_the_meeting_block(), "letting go over the drop before the block lands on it %s" % where())
	check(not touched[0], "the ride never touches the teleport")
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	check(level._current_checkpoint == checkpoint.get_path(), "the landing takes the second checkpoint")
	metric("rail_seconds", snappedf(took / float(Engine.physics_ticks_per_second), 0.01))
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await finish()


func test_letting_go_of_the_rail_too_early_or_too_late_only_costs_a_respawn() -> void:
	await begin(LEVEL)
	var first := checkpoint_near(FIRST_CHECKPOINT)
	for release_x in [158.5, 169.0, INF]:
		await _respawn_on_the_first_checkpoint()
		var touched := [false]
		var took := await _ride(release_x, touched)
		check(took != -2, "it hooks the carriage")
		check(not _on_the_meeting_block() and not touched[0], "letting go at %.1f misses the block without touching the teleport %s" % [release_x, where()])
		if deaths == 0:
			check(player().is_on_floor() and cell().y > MEETING_ROW + 0.5, "a miss that lives lands on the low crumbling route %s" % where())
			await die_and_respawn()
		else:
			await wait_alive()
			deaths = 0
		check(player().global_position.distance_to(first.global_position) < 24.0, "the respawn is on the first checkpoint %s" % where())
		await physics_frames(2)
		check(_rail().carriage_position().distance_to(RAIL_START) < 1.0 and not _rail().is_ridden(), "the carriage is back at the start of its rail")
	await finish()
