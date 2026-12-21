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
