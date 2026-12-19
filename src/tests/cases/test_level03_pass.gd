extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level03/Level03.tscn"
const FIRST_CHECKPOINT := Vector2(1944, -1012)
const MEETING_CHECKPOINT := Vector2(2712, -595)
const MEETING_ROW := -36
const RAIL_START := Vector2(2128, -928)
const GOOD_RELEASE_X := 163.6


class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func _take_the_teleport(chance: float) -> void:
	var teleport: Area2D = level.get_node("Teleports/TeleportArea")
	teleport.correct_chance = chance
	await release_inputs()
	player().velocity = Vector2.ZERO
	player().teleport(teleport.global_position)
	await until(func() -> bool: return player().global_position.distance_to(teleport.global_position) > 300.0, 240)


func _lands_on_the_meeting_block() -> bool:
	return await until_landed(MEETING_ROW, 167.5, 172.0, 240)


func test_the_lucky_teleport_lands_on_the_new_checkpoint() -> void:
	await begin(LEVEL)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 3 has two checkpoints")
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	check(checkpoint.global_position.distance_to(MEETING_CHECKPOINT) < 1.0, "the second checkpoint stands on the block where both teleport outcomes meet")
	await _take_the_teleport(1.0)
	check(await _lands_on_the_meeting_block(), "the lucky teleport drops the player on the stepped block %s" % where())
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	check(level._current_checkpoint == checkpoint.get_path(), "landing there takes the checkpoint")
	await check_checkpoint_respawn(checkpoint)
	await finish()


func test_the_unlucky_teleport_still_lands_short_of_the_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	await _take_the_teleport(0.0)
	check(await until(func() -> bool: return player().is_on_floor() and cell().x < 135.0, 240), "the unlucky teleport still drops the player on the low crumbling platforms %s" % where())
	await physics_frames(30)
	check(level._current_checkpoint != checkpoint.get_path(), "the unlucky landing does not take the new checkpoint")
	await finish()


func test_a_fall_after_the_new_checkpoint_skips_the_gamble() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	await _take_the_teleport(1.0)
	await _lands_on_the_meeting_block()
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(175.0, 1, 120)
	await until(func() -> bool: return deaths > 0, 600)
	check(deaths > 0, "running off the stepped block ends in a death")
	await wait_alive()
	deaths = 0
	check(await _lands_on_the_meeting_block(), "the respawn is on the stepped block, past the teleport %s" % where())
	await finish()


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()


func _rail() -> RailHook:
	return level.get_node("Platforms/RailHook") as RailHook


func _hook() -> Node2D:
	return player().get_node("GrapplingHook")


func _teleport() -> Area2D:
	return level.get_node("Teleports/TeleportArea")


## Fires the hook at the carriage's strap the way a click there would.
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


func _on_the_meeting_block() -> bool:
	return player().is_on_floor() and cell().y > MEETING_ROW - 0.25 and cell().y < MEETING_ROW + 1.25 and cell().x > 167.5 and cell().x < 175.0


## Hooks the carriage from the first checkpoint, rides and lets go once past release_x; returns the ticks from the shot to the landing, -1 if the player died, -2 if never hooked.
func _ride_from_the_checkpoint(release_x: float, touched_teleport: Array) -> int:
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return player().is_on_floor(), 60)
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


func test_the_rail_past_the_teleport_lands_a_good_release_on_the_meeting_block() -> void:
	await begin(LEVEL)
	var rail := _rail()
	check(rail != null and rail.mode == RailHook.Mode.RIDE and rail.carriage_position().distance_to(RAIL_START) < 1.0, "a ride rail waits just below and right of the first checkpoint")
	var checkpoint := checkpoint_near(MEETING_CHECKPOINT)
	var touched := [false]
	var took := await _ride_from_the_checkpoint(GOOD_RELEASE_X, touched)
	check(took > 0 and _on_the_meeting_block(), "letting go over the drop before the block lands on it %s" % where())
	check(not touched[0], "the ride never touches the teleport")
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	check(level._current_checkpoint == checkpoint.get_path(), "the landing takes the second checkpoint")
	metric("rail_seconds", snappedf(took / float(Engine.physics_ticks_per_second), 0.01))
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await finish()


func test_jumping_into_the_teleport_from_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	_teleport().correct_chance = 1.0
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return player().is_on_floor(), 60)
	var start := Engine.get_physics_frames()
	await run_and_jump_at(122.6, 1, 120)
	var entered := await until(func() -> bool: return _teleport()._is_teleporting, 90)
	check(entered, "a running jump off the checkpoint block reaches the teleport %s" % where())
	check(await _lands_on_the_meeting_block(), "the lucky teleport still lands on the meeting block %s" % where())
	metric("lucky_teleport_seconds", snappedf(seconds_since(start), 0.01))
	check(not _rail().is_ridden() and _rail().carriage_position().distance_to(RAIL_START) < 1.0, "the rail stays put")
	await finish()


func test_letting_go_of_the_rail_too_early_or_too_late_only_costs_a_respawn() -> void:
	await begin(LEVEL)
	var first := checkpoint_near(FIRST_CHECKPOINT)
	for release_x in [158.5, 167.5, INF]:
		var touched := [false]
		var took := await _ride_from_the_checkpoint(release_x, touched)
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
