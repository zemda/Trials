extends AbilityTest

const ROOM := "res://tests/fixtures/ward_room.tscn"

var WARD := AbilityCatalog.flag(PlayerAbilities.WARD)


func _room() -> void:
	level = await load_level(ROOM)
	player().abilities.set_all(WARD)
	await physics_frames(5)


func _spitter() -> Enemy:
	return level.find_child("*Spitter*", true, false) as Enemy


func _shot() -> Projectile:
	for node in get_tree().get_nodes_in_group("debris"):
		if node is Projectile:
			return node
	return null


func _wait_for_shot() -> Projectile:
	for i in 600:
		await get_tree().physics_frame
		if _shot() != null:
			return _shot()
	return null


func _gone(id: int) -> bool:
	var node := instance_from_id(id) as Node
	return node == null or node.is_queued_for_deletion()


func test_a_ward_turns_a_shot_back_and_it_takes_the_shooter_down() -> void:
	await _room()
	var spitter := _spitter()
	var spitter_id := spitter.get_instance_id()
	player().global_position = spitter.global_position + Vector2(-110.0, 0.0)
	player().velocity = Vector2.ZERO
	var turned := [0]
	player().ward.turned.connect(func(_shot: Projectile) -> void: turned[0] += 1)
	var shot := await _wait_for_shot()
	check(shot != null, "the spitter shoots at the player")
	if shot == null:
		return
	for i in 120:
		if shot.global_position.distance_to(player().global_position + Vector2(0.0, -16.0)) < 34.0:
			break
		await get_tree().physics_frame
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(turned[0] == 1, "the ring turns the shot")
	check(not player().ward.is_cooling_down(), "a turned shot costs no cooldown")
	await ticks_until(func() -> bool: return _gone(spitter_id), 120)
	check(_gone(spitter_id), "the returned shot brings the shooter down")
	check(not player().is_dead, "the player is unharmed")
	player().die()
	for i in 300:
		await get_tree().physics_frame
		if not player().is_dead and not level.is_respawning():
			break
	await physics_frames(3)
	check(_spitter() != null and not _gone(_spitter().get_instance_id()), "the shooter is back after the respawn")


func test_a_ward_without_the_ability_does_nothing() -> void:
	await arena(0)
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(not player().ward.is_up(), "no ward without the ability")
	await clear()
