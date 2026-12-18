extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level03/Level03.tscn"
const FIRST_CHECKPOINT := Vector2(1944, -1012)
const MEETING_CHECKPOINT := Vector2(2712, -595)
const MEETING_ROW := -36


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
