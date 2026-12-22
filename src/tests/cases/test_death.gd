extends TrialsTest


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
	check(absf(player().global_position.x - start.x) < 40.0 and absf(player().global_position.y - start.y) < 150.0,
			"the player is back at the start (at %s)" % player().global_position)
	check(not player().is_dead, "the player is alive again")
	player().player_death.disconnect(count)


func test_respawn_shows_the_cover_without_loading_progress() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(40)
	var screen: CanvasLayer = get_tree().get_first_node_in_group("loading_screen")
	var progress_box: Control = screen.get_node("Control/CenterContainer")

	var level: LevelManager = get_tree().current_scene
	player().die()
	await physics_frames(ceili(level.respawn_delay * Engine.physics_ticks_per_second) + 2)
	check(screen.visible, "a respawn covers the screen")
	check(not progress_box.visible, "a respawn shows no loading text or bar")
	await physics_frames(60)
	check(not screen.visible, "the cover is gone after the respawn")

	LoadingScreen.show_loading_screen(true, "Level 03")
	check(progress_box.visible, "loading a level still shows its progress")
	check(screen.get_node("Control/CenterContainer/VBoxContainer/Title").text == "Level 03", "the loading screen names the level")
	LoadingScreen.hide_loading_screen()
	await physics_frames(40)


func test_dust_is_raised_where_the_player_stood() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(30)
	var fx := player().get_node("PlayerEffects") as PlayerEffects
	var stood := player().global_position
	check(player().is_on_floor(), "the player stands on the floor")
	var jumps := fx.jump_count
	press("move_up")
	await physics_frames(8)
	release("move_up")
	check(fx.jump_count == jumps + 1, "the jump raised dust")
	check(player().global_position.y < stood.y - 10.0, "the player is in the air")
	for puff: CPUParticles2D in fx._jump_puff:
		check(absf(puff.global_position.y - stood.y) < 3.0, "jump dust starts at the floor, not under the player in the air")
		check(absf(puff.global_position.x - stood.x) < 10.0, "jump dust starts at the feet")
	await release_inputs()


func test_a_checkpoint_counts_from_the_moment_it_is_touched() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(40)
	var checkpoint: Node2D = get_tree().get_nodes_in_group("checkpoints")[0]
	player().global_position = checkpoint.global_position + Vector2(0.0, -4.0)
	player().velocity = Vector2.ZERO
	await physics_frames(3)
	player().die()
	await physics_frames(90)
	check(player().global_position.distance_to(checkpoint.global_position) < 60.0,
			"dying right after touching a checkpoint respawns there (at %s, checkpoint %s)" % [player().global_position.round(), checkpoint.global_position])


func test_two_killers_in_one_tick_are_one_death() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(40)
	var deaths := [0]
	var count := func() -> void: deaths[0] += 1
	player().player_death.connect(count)
	player().die()
	player().die()
	await physics_frames(90)
	check(deaths[0] == 1, "a player killed twice at once dies once (got %d)" % deaths[0])
	check(not player().is_dead, "the player is alive again")
	player().die()
	await physics_frames(90)
	check(deaths[0] == 2, "the next death counts again (got %d)" % deaths[0])
	player().player_death.disconnect(count)


func test_nothing_from_before_a_death_carries_over_to_the_respawn() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(40)
	player().knockback(Vector2(1, -0.3), 100.0, false)
	player().wind.air_speed = 80.0
	await physics_frames(3)
	player().die()
	check(player().velocity == Vector2.ZERO and player().wind.air_speed == 0.0, "a death leaves the body moving (%s)" % player().velocity)
	var pushed := false
	for tick in 90:
		await get_tree().physics_frame
		pushed = pushed or player()._knockback_velocity != Vector2.ZERO or player()._is_in_knockback
	check(not player().is_dead, "the player is alive again")
	check(not pushed, "the knockback from before the death went on after the respawn")


func test_the_corpse_is_gone_when_control_returns() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	await physics_frames(40)
	var level: LevelManager = get_tree().current_scene
	player().die()
	await physics_frames(5)
	var corpses := get_tree().current_scene.get_children().filter(func(n: Node) -> bool: return n.get_script() == preload("res://nodes/player/rig/limp_body.gd"))
	check(corpses.size() == 1, "death leaves one corpse (got %d)" % corpses.size())
	await physics_frames(ceili(level.respawn_delay * Engine.physics_ticks_per_second) + 2)
	check(not is_instance_valid(corpses[0]), "the corpse is freed by the respawn")


func test_a_pause_right_after_a_death_waits_with_the_respawn() -> void:
	var level: LevelManager = await load_level("res://levels/level01/Level01.tscn")
	level.respawn_delay = 0.1
	player().die()
	await physics_frames(2)
	await tap_key(KEY_P)
	check(get_tree().paused, "P pauses while he falls")
	await physics_frames(12)
	check(not LoadingScreen.is_shown(), "the pause menu is not covered")
	check(player().is_dead, "the respawn waits for the end of the pause")
	await tap_key(KEY_P)
	check(not get_tree().paused, "P closes the pause again")
	await physics_frames(12)
	check(not player().is_dead and GameManager.is_player_input_enabled(), "he wakes once the pause is closed")
	get_tree().paused = false
