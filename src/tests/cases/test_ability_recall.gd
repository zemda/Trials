extends AbilityTest

var RECALL := AbilityCatalog.flag(PlayerAbilities.RECALL)


func _history_ticks() -> int:
	return roundi(player().recall.seconds * Engine.physics_ticks_per_second)


func _run_right(ticks: int) -> Array[Vector2]:
	var seen: Array[Vector2] = []
	press("move_right")
	for i in ticks:
		await get_tree().physics_frame
		seen.append(player().global_position)
	release("move_right")
	return seen


func _recall() -> void:
	await tap(AbilityInputs.RECALL)
	await ticks_until(func() -> bool: return state() == &"RECALL", 5)
	await ticks_until(func() -> bool: return state() != &"RECALL", 30)


func test_recall_returns_to_where_the_player_was_a_second_ago() -> void:
	await arena(RECALL)
	var seen := await _run_right(_history_ticks() + 20)
	var speed := player().velocity.x
	var expected := seen[seen.size() - _history_ticks()]
	await tap(AbilityInputs.RECALL)
	await ticks_until(func() -> bool: return state() == &"RECALL", 5)
	check(state() == &"RECALL", "the press starts a recall")
	check_near(player().global_position.x, expected.x, 6.0, "the player is back where they were a second ago")
	await ticks_until(func() -> bool: return state() != &"RECALL", 30)
	check(state() != &"RECALL", "the blink ends")
	check_near(player().velocity.x, speed, 1.0, "the speed from back then is kept")
	check(not player().recall.is_full(), "the history starts over after a recall")
	await clear()


func test_nothing_to_recall_to_before_a_second_has_passed() -> void:
	await arena(RECALL)
	await tap(AbilityInputs.RECALL)
	await physics_frames(5)
	check(state() != &"RECALL", "a fresh player has no past to go back to")
	await _run_right(_history_ticks() + 2)
	check(player().recall.is_full(), "after a second the past is there")
	await _recall()
	await tap(AbilityInputs.RECALL)
	await physics_frames(5)
	check(state() != &"RECALL", "a second recall right after the first does nothing")
	await clear()


func test_one_charge_until_the_ground_refills_it() -> void:
	await arena(RECALL)
	press("move_up")
	await physics_frames(2)
	release("move_up")
	await _run_right(_history_ticks() + 2)
	await physics_frames(1)
	player().global_position.y -= 200.0
	await physics_frames(2)
	await tap(AbilityInputs.RECALL)
	await ticks_until(func() -> bool: return state() == &"RECALL", 5)
	check(not player().recall.charged, "recall spends the charge")
	check(not player().abilities.is_charged(PlayerAbilities.RECALL), "the hud sees it spent")
	await ticks_until(func() -> bool: return player().is_on_floor(), 120)
	await physics_frames(2)
	check(player().recall.charged, "the ground refills it")
	await clear()


func test_recalling_into_a_hazard_kills() -> void:
	await arena(RECALL)
	var seen := await _run_right(_history_ticks() + 10)
	var spot := seen[seen.size() - _history_ticks()]
	var hazard := Area2D.new()
	hazard.collision_layer = 4
	hazard.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(32.0, 48.0)
	shape.shape = box
	hazard.add_child(shape)
	add(hazard, spot + Vector2(0.0, -16.0))
	var deaths := [0]
	player().player_death.connect(func() -> void: deaths[0] += 1)
	await _recall()
	await physics_frames(5)
	check(deaths[0] == 1, "arriving inside a hazard kills the player")
	await clear()


func test_death_clears_the_past() -> void:
	await arena(RECALL)
	await _run_right(_history_ticks() + 2)
	check(player().recall.is_full(), "the past is full")
	player().die()
	await physics_frames(2)
	check(not player().recall.is_full(), "dying forgets the past")
	check(player().recall.charged, "dying refills the charge")
	await clear()


func test_the_afterimage_shows_the_landing_spot() -> void:
	await arena(RECALL)
	var ghost := player().get_node("RecallTrail/RecallGhost") as RecallGhost
	check(not ghost.is_showing(), "no afterimage while there is no past")
	var seen := await _run_right(_history_ticks() + 10)
	check(ghost.is_showing(), "the afterimage appears once the past is a second long")
	check_near(ghost.landing().x, seen[seen.size() - _history_ticks()].x, 6.0, "it hangs where recall would land")
	await clear()


func test_recall_fizzles_when_the_spot_is_inside_a_solid() -> void:
	await arena(RECALL)
	var seen := await _run_right(_history_ticks() + 20)
	var spot := seen[seen.size() - _history_ticks()]
	solid(spot + Vector2(0.0, -30.0), Vector2(40.0, 60.0))
	var here := player().global_position.x
	await tap(AbilityInputs.RECALL)
	await physics_frames(6)
	check(state() != &"RECALL", "no blink into a solid")
	check(player().global_position.x >= here - 1.0, "the player stays put")
	check(player().recall.charged, "the charge is not spent")
	await clear()


func test_recall_is_ignored_in_states_that_own_the_body() -> void:
	await arena(RECALL | AbilityCatalog.flag(PlayerAbilities.SLAM))
	for name in [&"SLAM_WINDUP", &"SLAM", &"KNOCKBACK", &"SWINGING", &"GRAPPLING"]:
		await place(ORIGIN)
		await _run_right(_history_ticks() + 20)
		player().fsm.change_state_to(player().fsm.states[name])
		await between_ticks()
		press(AbilityInputs.RECALL)
		await physics_frames(2)
		release(AbilityInputs.RECALL)
		check(state() != &"RECALL", "recall ignored in %s" % name)
	await clear()
