extends TrialsTest
## Level 2's route needs its first Assassin: its blast carries the player to the first seesaw.

const LEVEL := "res://levels/level02/Level02.tscn"
const JUMP_FROM_X := -346.0


func test_first_assassin_keeps_its_spot() -> void:
	var level: Node = await load_level(LEVEL)
	var assassin: Assasin = level.get_node("Enemies/Assassin2")
	await physics_frames(30)
	var spot: Vector2 = assassin.global_position
	var furthest := 0.0
	# The player waits in sight at the start, a jump the Assassin could make.
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(assassin):
			break
		furthest = maxf(furthest, assassin.global_position.distance_to(spot))
	check(is_instance_valid(assassin), "the Assassin is still there after 10 s")
	check(furthest < 1.0, "the Assassin never left its spot (moved %.1f px)" % furthest)
	metric("level2_assassin_drift_px", furthest)


func test_first_assassin_stays_after_a_respawn() -> void:
	var level: Node = await load_level(LEVEL)
	await physics_frames(30)
	var spot: Vector2 = level.get_node("Enemies/Assassin2").global_position
	player().die()
	await physics_frames(90)
	var assassin: Assasin = null
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if enemy is Assasin and enemy.global_position.distance_to(spot) < 8.0:
			assassin = enemy
	if not check(assassin != null, "the Assassin is back on its spot after the respawn"):
		return
	check(assassin.stay_in_place, "the re-created Assassin still stays in place")
	await physics_frames(360)
	check(is_instance_valid(assassin) and assassin.global_position.distance_to(spot) < 1.0,
			"the re-created Assassin keeps its spot")


func test_blast_carries_the_player_to_the_first_seesaw() -> void:
	var level: Node = await load_level(LEVEL)
	var seesaw: Node2D = level.find_child("Seesaw5", true, false)
	var deaths := [0]
	var count := func() -> void: deaths[0] += 1
	player().player_death.connect(count)
	await physics_frames(30)

	press("move_right")
	var jumped := false
	var thrown := false
	var landed_at := Vector2.INF
	for i in 240:
		await get_tree().physics_frame
		var at: Vector2 = player().global_position
		if not jumped and at.x > JUMP_FROM_X:
			press("move_up")
			jumped = true
		if player()._is_in_knockback and not thrown:
			thrown = true
			release("move_up")
		if thrown and player().is_on_floor():
			landed_at = at
			break
		if deaths[0] > 0:
			break
	await release_inputs()
	player().player_death.disconnect(count)

	check(thrown, "jumping over the Assassin sets off its blast")
	check(deaths[0] == 0, "the player survives the jump")
	if check(landed_at != Vector2.INF, "the player lands after the blast"):
		check(landed_at.x > -60.0, "the blast carries the player to the seesaw (landed at %s)" % landed_at.round())
		if seesaw != null:
			metric("level2_boost_landing_from_seesaw_px", landed_at.x - seesaw.global_position.x)
