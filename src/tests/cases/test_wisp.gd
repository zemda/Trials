extends TrialsTest

const WISP_SCENE := preload("res://nodes/enemy/wisp/Wisp.tscn")
const LEVEL := "res://levels/level01/Level01.tscn"
const ORIGIN := Vector2(0.0, -6000.0)
const CHEST := Vector2(0.0, -14.0)

var _level: Node
var _wisp: Wisp
var _walls: Array[StaticBody2D] = []
var _chest := Vector2.ZERO


func _begin() -> void:
	_level = await load_level(LEVEL)
	_wisp = WISP_SCENE.instantiate()
	_level.add_child(_wisp)
	_wisp.global_position = ORIGIN
	_chest = ORIGIN + Vector2(100.0, 0.0)
	await _hold(2)


func _end() -> void:
	player().is_dead = false
	_wisp.queue_free()
	for wall in _walls:
		wall.queue_free()
	_walls.clear()
	await physics_frames(2)


func _wall(x: float) -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(4.0, 400.0)
	shape.shape = rectangle
	wall.add_child(shape)
	_level.add_child(wall)
	wall.global_position = ORIGIN + Vector2(x, 0.0)
	_walls.append(wall)


func _hold(frames: int) -> void:
	for i in frames:
		player().global_position = _chest - CHEST
		player().velocity = Vector2.ZERO
		await get_tree().physics_frame


func _until(state: StringName, max_frames: int) -> int:
	for i in max_frames:
		if _wisp.fsm.current_state.state_name == state:
			return i
		await _hold(1)
	return -1


func _state() -> StringName:
	return _wisp.fsm.current_state.state_name


func test_stays_in_hover_when_the_player_is_out_of_range() -> void:
	await _begin()
	_chest = ORIGIN + Vector2(_wisp.sight_range + 80.0, 0.0)
	await _hold(120)
	check(_state() == &"HOVER", "still hovering (state %s)" % _state())
	await _end()


func test_stays_in_hover_when_a_wall_blocks_the_view() -> void:
	await _begin()
	_wall(50.0)
	await _hold(120)
	check(_state() == &"HOVER", "still hovering behind a wall (state %s)" % _state())
	await _end()


func test_hover_stays_near_home_and_bobs() -> void:
	await _begin()
	_chest = ORIGIN + Vector2(5000.0, 0.0)
	var low := INF
	var high := -INF
	for i in 180:
		await _hold(1)
		low = minf(low, _wisp.global_position.y)
		high = maxf(high, _wisp.global_position.y)
	check(high - low > 1.0, "it bobs (range %.2f)" % (high - low))
	check(low >= ORIGIN.y - _wisp.bob_height - 0.01 and high <= ORIGIN.y + _wisp.bob_height + 0.01, "it stays within bob_height of home")
	check_near(_wisp.global_position.x, ORIGIN.x, 0.01, "it does not drift sideways")
	await _end()


func test_seeing_the_player_starts_the_aim_and_nothing_happens_before_it_ends() -> void:
	await _begin()
	var frames := await _until(&"AIM", 10)
	check(frames >= 0, "the aim started (state %s)" % _state())
	var start := _wisp.global_position
	var aim_frames := int(_wisp.telegraph_time * 60.0) - 4
	for i in aim_frames:
		await _hold(1)
		check(_state() == &"AIM", "still aiming at frame %d (state %s)" % [i, _state()])
		if _state() != &"AIM":
			break
	check_near(_wisp.global_position.distance_to(start), 0.0, 0.01, "the Wisp stands still while aiming")
	check(not _wisp.hit_player and player()._knockback_velocity == Vector2.ZERO, "no knockback during the telegraph")
	check(not _wisp.aim_locked or _wisp.aim_time_left <= _wisp.lock_time + 0.001, "it locks only in the last lock_time")
	await _end()


func test_aim_gives_up_when_the_player_hides_before_the_lock() -> void:
	await _begin()
	await _until(&"AIM", 10)
	await _hold(5)
	_wall(50.0)
	await _hold(5)
	check(_state() == &"HOVER", "it gave up (state %s)" % _state())
	check(_wisp.cooldown_left > 0.0, "there is a short cooldown after giving up")
	await _end()


func test_dash_goes_where_the_player_was_at_the_lock() -> void:
	await _begin()
	await _until(&"AIM", 10)
	for i in 60:
		if _wisp.aim_locked:
			break
		await _hold(1)
	check(_wisp.aim_locked, "the aim locked")
	var locked: Vector2 = _wisp.aim_direction
	check(locked.dot(Vector2.RIGHT) > 0.99, "it aimed at the player (%s)" % locked)
	_chest = ORIGIN + Vector2(0.0, 150.0)
	await _until(&"DASH", 20)
	check(_state() == &"DASH", "the dash started (state %s)" % _state())
	var start := _wisp.global_position
	await _hold(6)
	var travelled := _wisp.global_position - start
	check(travelled.length() > 20.0, "it moved (%.1f px)" % travelled.length())
	check(travelled.normalized().dot(locked) > 0.99, "it flew along the locked direction (%s)" % travelled.normalized())
	check(not _wisp.hit_player, "it did not hit the moved player")
	await _end()


func test_dash_stops_at_a_wall_and_never_exceeds_its_distance() -> void:
	await _begin()
	_wisp.sight_range = 600.0
	_chest = ORIGIN + Vector2(500.0, 0.0)
	await _until(&"DASH", 60)
	var start := _wisp.global_position
	var furthest := 0.0
	for i in 60:
		await _hold(1)
		furthest = maxf(furthest, _wisp.global_position.distance_to(start))
		if _state() != &"DASH":
			break
	check(_state() != &"DASH", "the dash ended (state %s)" % _state())
	check(furthest <= _wisp.dash_distance + 0.01, "it flew %.2f px, at most dash_distance" % furthest)
	check(furthest > _wisp.dash_distance - 1.0, "with nothing in the way it flies the whole distance (%.2f)" % furthest)
	await _end()

	await _begin()
	_wisp.sight_range = 600.0
	_chest = ORIGIN + Vector2(500.0, 0.0)
	await _until(&"AIM", 10)
	await _hold(int(_wisp.telegraph_time * 60.0) - 2)
	_chest = ORIGIN + Vector2(0.0, 300.0)
	_wall(100.0)
	await _until(&"RECOVER", 60)
	check(_state() == &"RECOVER", "the wall ended the dash (state %s)" % _state())
	check(_wisp.global_position.x < 98.0 and _wisp.global_position.x > 80.0, "it stopped at the wall (x %.1f)" % _wisp.global_position.x)
	await _end()


func test_hit_knocks_back_once_along_the_dash_and_ends_it() -> void:
	await _begin()
	await _until(&"DASH", 80)
	check(_state() == &"DASH", "dashing")
	await _until(&"RECOVER", 40)
	check(_state() == &"RECOVER", "the hit ended the dash (state %s)" % _state())
	check(_wisp.hit_player, "the hit was registered")
	var shove: Vector2 = player()._knockback_velocity
	check(shove.length() > 0.5 * _wisp.knockback_force, "the player was shoved (%s)" % shove)
	check(shove.normalized().dot(Vector2.RIGHT) > 0.9, "along the dash direction (%s)" % shove.normalized())
	check(shove.y < 0.0, "with a slight lift")
	check(_wisp.global_position.x < _chest.x, "it stopped at the player (x %.1f)" % _wisp.global_position.x)
	var before := shove
	await _hold(10)
	check(_wisp.fsm.current_state.state_name != &"DASH", "no second dash")
	check(player()._knockback_velocity.length() <= before.length() + 0.01, "no second shove")
	await _end()


func test_returns_home_and_waits_out_the_cooldown() -> void:
	await _begin()
	await _until(&"DASH", 80)
	await _until(&"RECOVER", 40)
	_chest = ORIGIN + Vector2(5000.0, 0.0)
	await _until(&"RETURN", 60)
	check(_state() == &"RETURN", "returning (state %s)" % _state())
	check(_wisp.collision_mask == 0, "it passes through tiles while returning")
	await _until(&"HOVER", 400)
	check(_state() == &"HOVER", "hovering again (state %s)" % _state())
	check(_wisp.global_position.distance_to(ORIGIN) < 2.0, "back home (at %s)" % _wisp.global_position)
	check(_wisp.collision_mask != 0, "world collision is back")
	_chest = ORIGIN + Vector2(100.0, 0.0)
	await _hold(int(_wisp.attack_cooldown * 60.0) - 6)
	check(_state() == &"HOVER", "it does not attack during the cooldown (state %s)" % _state())
	await _hold(20)
	check(_state() == &"AIM", "it attacks after the cooldown (state %s)" % _state())
	await _end()


func test_a_dead_player_is_ignored() -> void:
	await _begin()
	player().is_dead = true
	await _hold(120)
	check(_state() == &"HOVER", "a dead player is not attacked (state %s)" % _state())
	await _end()


func test_dash_distance_is_speed_times_time() -> void:
	await _begin()
	_wisp.dash_distance = 5000.0
	_wisp.fsm.set_physics_process(false)
	var dash: FSMState = _wisp.get_node("FSM/state_dash")
	_wisp.aim_direction = Vector2.RIGHT
	dash._enter()
	var start := _wisp.global_position
	for i in 60:
		dash.update(1.0 / 60.0)
	var at_60 := _wisp.global_position.x - start.x
	check_near(at_60, _wisp.dash_speed, 0.5, "60 ticks of 1/60 s cover dash_speed")
	start = _wisp.global_position
	for i in 144:
		dash.update(1.0 / 144.0)
	check_near(_wisp.global_position.x - start.x, _wisp.dash_speed, 0.5, "144 ticks of 1/144 s cover the same")
	start = _wisp.global_position
	for i in 30:
		dash.update(1.0 / 30.0)
	check_near(_wisp.global_position.x - start.x, _wisp.dash_speed, 0.5, "30 ticks of 1/30 s cover the same")
	await _end()


func test_zero_timings_do_not_break_the_hover() -> void:
	await _begin()
	_chest = ORIGIN + Vector2(5000.0, 0.0)
	_wisp.bob_period = 0.0
	_wisp.recover_time = 0.0
	await _hold(30)
	check(_wisp.global_position.is_finite(), "the hover stays put (at %s)" % _wisp.global_position)
	for property in _wisp.get_property_list():
		if property["name"] in ["bob_period", "recover_time", "telegraph_time", "dash_speed", "return_speed"]:
			var low := float(String(property["hint_string"]).get_slice(",", 0))
			check(property["hint"] == PROPERTY_HINT_RANGE and low > 0.0, "%s cannot be set to 0 in the editor" % property["name"])
	await _end()


func test_a_wisp_out_of_the_tree_stops_listening_to_physics_frames() -> void:
	await _begin()
	var before := get_tree().physics_frame.get_connections().size()
	_level.remove_child(_wisp)
	check(get_tree().physics_frame.get_connections().size() == before - 1, "the overlay let go of physics_frame")
	_wisp.free()
	_wisp = WISP_SCENE.instantiate()
	await _end()


func test_settings_made_in_a_level_survive_a_respawn() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var wisp: Wisp = preload("res://nodes/enemy/wisp/Wisp.tscn").instantiate()
	wisp.sight_range = 123.0
	wisp.dash_distance = 77.0
	level.add_child(wisp)
	wisp.global_position = Vector2(0.0, -6000.0)
	await physics_frames(2)
	var manager := get_tree().get_first_node_in_group("level_manager")
	manager._store_initial_level_state()
	manager._recreate_nodes()
	await physics_frames(ceili(manager.respawn_delay * Engine.physics_ticks_per_second) + 30)

	var recreated: Array[Wisp] = []
	for node in get_tree().get_nodes_in_group("storable"):
		if node is Wisp:
			recreated.append(node)
	check(recreated.size() == 1, "one Wisp after the respawn (got %d)" % recreated.size())
	if recreated.size() == 1:
		check(recreated[0] != wisp, "it is a new instance")
		check_near(recreated[0].sight_range, 123.0, 0.001, "sight_range survives")
		check_near(recreated[0].dash_distance, 77.0, 0.001, "dash_distance survives")
		check_near(recreated[0].telegraph_time, 0.5, 0.001, "untouched settings keep their defaults")
		check(recreated[0].home.distance_to(Vector2(0.0, -6000.0)) < 4.0, "it is back at its home")
		recreated[0].queue_free()
	await physics_frames(2)
