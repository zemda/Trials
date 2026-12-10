extends TrialsTest
## Dying: falling out of the level is handled like any other death.


func test_falling_out_of_the_level_is_one_ordinary_death() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var start: Vector2 = level.get_node("PlayerStartPoint").global_position
	var deaths := [0]
	var count := func() -> void: deaths[0] += 1
	player().player_death.connect(count)

	player().global_position = Vector2(start.x, level.respawn_height + 100.0)
	player().velocity = Vector2.ZERO
	await physics_frames(90)

	check(deaths[0] == 1, "the death is announced exactly once (got %d)" % deaths[0])
	# The start point hangs a little above the floor the player lands on.
	check(absf(player().global_position.x - start.x) < 40.0 and absf(player().global_position.y - start.y) < 150.0,
			"the player is back at the start (at %s)" % player().global_position)
	check(not player().is_dead, "the player is alive again")
	player().player_death.disconnect(count)
