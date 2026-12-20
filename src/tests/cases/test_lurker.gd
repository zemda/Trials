extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const LURKER := "res://nodes/enemy/lurker/lurker.tscn"
const SKY := Vector2(0.0, -6000.0)


func _lurker(at: Vector2) -> LurkingEnemy:
	var lurker: LurkingEnemy = load(LURKER).instantiate()
	get_tree().current_scene.add_child(lurker)
	lurker.global_position = at
	return lurker


func _hold_player(frames: int) -> void:
	for i in frames:
		player().global_position = SKY
		player().velocity = Vector2.ZERO
		await get_tree().physics_frame


func test_a_respawned_lurker_keeps_its_ceiling() -> void:
	await load_level(LEVEL)
	var lurker := _lurker(SKY)
	await physics_frames(2)
	var manager := get_tree().get_first_node_in_group("level_manager")
	manager._store_initial_level_state()
	manager._recreate_nodes()
	await physics_frames(ceili(manager.respawn_delay * Engine.physics_ticks_per_second) + 30)
	var found: LurkingEnemy = null
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is LurkingEnemy and node != lurker and node.global_position.distance_to(SKY) < 1.0:
			found = node
	if check(found != null, "the lurker is re-created on its spot"):
		check(found.home.distance_to(SKY) < 1.0,
				"its ceiling is where it was placed (%s)" % found.home)
		found.queue_free()


func test_a_state_change_never_chains_into_a_second_one() -> void:
	await load_level(LEVEL)
	var lurker := _lurker(SKY + Vector2(200.0, 0.0))
	lurker._gravity_enabled = false
	lurker.init_references(null, player(), null)
	lurker.home = SKY + Vector2(200.0, -32.0)
	await _hold_player(2)
	lurker.fsm.change_state_to(lurker.fsm.states.RETURNING_TO_CEILING)
	var last: FSMState = lurker.fsm.current_state
	var changes := 0
	for i in 30:
		await _hold_player(1)
		var now: FSMState = lurker.fsm.current_state
		if now == last:
			continue
		changes += 1
		check(lurker.fsm.state_history.back() == last,
				"%s went on to %s in the same tick" % [lurker.fsm.state_history.back().name, now.name])
		last = now
	check(changes > 0, "staging: the lurker gave up on the ceiling")
	check(last.name == "state_chasing", "it ends up chasing the player it sees (%s)" % last.name)
	lurker.queue_free()


func test_drop_odds_per_second_do_not_depend_on_the_tick_rate() -> void:
	var odds := 0.004
	var per_second := 1.0 - pow(1.0 - odds, 60.0)
	for rate: float in [30.0, 60.0, 120.0, 144.0]:
		var each := LurkingEnemy.chance_over(odds, 1.0 / rate)
		check_near(1.0 - pow(1.0 - each, rate), per_second, 0.0001, "the chance per second at %d ticks/s" % rate)
	check_near(LurkingEnemy.chance_over(odds, 1.0 / 60.0), odds, 0.000001, "the tuned odds hold at 60 ticks/s")
