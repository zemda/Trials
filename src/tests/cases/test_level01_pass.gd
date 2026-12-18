extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level01/Level01.tscn"
const FIRST_CHECKPOINT := Vector2(1688, -867)
const PITS_CHECKPOINT := Vector2(2360, -947)
const LAST_PIT_ONE_BLOCK := Vector2(2224, -1024)


func _jump_onto_the_raised_block() -> bool:
	await place(LAST_PIT_ONE_BLOCK)
	if not await run_and_jump_at(139.6, 1, 120):
		return check(false, "jump off the last block of the first pit %s" % where())
	return check(await until_landed(-58, 145.0, 150.0, 200), "land on the raised block between the pits %s" % where())


func test_the_raised_block_between_the_pits_holds_a_checkpoint() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(PITS_CHECKPOINT)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 1 has two checkpoints")
	check(checkpoint.global_position.distance_to(PITS_CHECKPOINT) < 1.0, "the second checkpoint stands on the raised block")
	if await _jump_onto_the_raised_block():
		await run_to(147.5, 1, 120)
		await stop()
		await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
		check(level._current_checkpoint == checkpoint.get_path(), "landing on the raised block takes the checkpoint")
	await finish()


func test_a_death_in_the_second_pit_does_not_replay_the_first() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(PITS_CHECKPOINT)
	if not await _jump_onto_the_raised_block():
		await finish()
		return
	await run_to(147.5, 1, 120)
	await stop()
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(152.0, 1, 120)
	check(await until(func() -> bool: return deaths > 0, 240) or deaths > 0, "running into the second pit kills")
	await wait_alive()
	await graphs_ready()
	deaths = 0
	check(cell().x > 143.0 and cell().x < 151.0, "the respawn is on the raised block, past the first pit %s" % where())
	await check_checkpoint_respawn_under_fire(checkpoint)
	await finish()


## The Lurker under the arch shoots knockback at anyone on the raised block, so a waiting player is nudged but never killed within a few seconds.
func check_checkpoint_respawn_under_fire(checkpoint: Checkpoint) -> void:
	check(level._current_checkpoint == checkpoint.get_path(), "the checkpoint between the pits is the current one")
	await die_and_respawn()
	check(player().global_position.distance_to(checkpoint.global_position) < 24.0, "the respawn is at the checkpoint (%s)" % where())
	await physics_frames(ticks(5.0))
	check(deaths == 0, "waiting 5 s after the respawn is safe (%d deaths)" % deaths)
	check(player().is_on_floor() and cell().x >= 143.0 and cell().x <= 150.9, "the player is still on the raised block %s" % where())


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()
