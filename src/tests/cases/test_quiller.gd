extends AbilityTest

const ROOM := "res://tests/fixtures/quiller_room.tscn"

var WARD := AbilityCatalog.flag(PlayerAbilities.WARD)


func _room() -> Quiller:
	level = await load_level(ROOM)
	player().abilities.set_all(WARD)
	await physics_frames(5)
	return _quiller()


func _quiller() -> Quiller:
	return level.find_child("*Quiller*", true, false) as Quiller


func _bolt() -> Bolt:
	for node in get_tree().get_nodes_in_group("debris"):
		if node is Bolt:
			return node
	return null


func _wait_for_bolt(limit: int) -> Bolt:
	for i in limit:
		await get_tree().physics_frame
		if _bolt() != null:
			return _bolt()
	return null


func _gone(id: int) -> bool:
	var node := instance_from_id(id) as Node
	return node == null or node.is_queued_for_deletion()


func _stand_before(quiller: Quiller, distance: float) -> void:
	await place(quiller.global_position + Vector2(-distance, -1.0))


func test_it_aims_for_its_windup_and_then_fires_at_the_player() -> void:
	var quiller := await _room()
	var started := Engine.get_physics_frames()
	await _stand_before(quiller, 150.0)
	var bolt := await _wait_for_bolt(180)
	check(bolt != null, "the quiller shoots")
	if bolt == null:
		return
	var seconds := float(Engine.get_physics_frames() - started) / Engine.physics_ticks_per_second
	check(seconds >= quiller.aim_time - 0.1 and seconds <= quiller.aim_time + 0.5, "it aims for about %.1f s first (took %.2f)" % [quiller.aim_time, seconds])
	check(bolt.velocity.x < 0.0 and absf(bolt.velocity.length() - quiller.bolt_speed) < 1.0, "the bolt flies at the player at its speed")
	await ticks_until(func() -> bool: return _bolt() == null, 90)
	check(_bolt() == null and not player().is_dead, "the bolt is gone after it hits")


func test_a_warded_bolt_takes_the_quiller_down_and_it_returns_after_death() -> void:
	var quiller := await _room()
	var id := quiller.get_instance_id()
	await _stand_before(quiller, 150.0)
	var bolt := await _wait_for_bolt(180)
	check(bolt != null, "the quiller shoots")
	if bolt == null:
		return
	for i in 120:
		if bolt.global_position.distance_to(player().global_position + Vector2(0.0, -16.0)) < 34.0:
			break
		await get_tree().physics_frame
	await tap(AbilityInputs.WARD)
	await ticks_until(func() -> bool: return _gone(id), 120)
	check(_gone(id), "the turned bolt kills the quiller")
	player().die()
	for i in 300:
		await get_tree().physics_frame
		if not player().is_dead and not level.is_respawning():
			break
	await physics_frames(3)
	check(_quiller() != null and not _gone(_quiller().get_instance_id()), "the quiller is back after the respawn")
	check(_bolt() == null, "no bolt survives the respawn")
