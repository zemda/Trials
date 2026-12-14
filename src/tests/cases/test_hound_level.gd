extends HoundTest

const LEVEL := "res://levels/level02/Level02.tscn"
const PLAYER_CELL := Vector2i(24, -2)
const CHASE_SECONDS := 60.0
const COST_SECONDS := 20.0
const IDLE_LIMIT := 0.25
const STUCK_SECONDS := 2.0
const STUCK_PX := 4.0
const SCRIPT := [
	[1.6, [&"move_right"]],
	[0.5, [&"move_right", &"move_up"]],
	[0.8, []],
	[2.0, [&"move_left"]],
	[0.5, [&"move_left", &"move_up"]],
	[0.6, []],
	[1.2, [&"move_right"]],
	[0.4, [&"move_up"]],
	[0.8, [&"move_left"]],
	[0.6, []],
]

var manager: PathfinderManager


func test_a_minute_of_chasing_a_moving_player() -> void:
	var hounds := await _setup([[HOUND, Vector2i(10, -2)], [RUNNER, Vector2i(14, -2)], [LEAPER, Vector2i(42, -2)]],
			{"lunge_range": 0.0})
	var stats := {}
	for hound in hounds:
		stats[hound] = {"idle": 0, "worst_idle": 0, "reversals": 0, "sign": 0, "stuck": 0, "anchor": hound.global_position,
				"anchor_tick": 0, "navigating_since": -1, "last_x": hound.global_position.x}
	var player_reversals := 0
	var player_sign := 0
	var total := ticks_for(CHASE_SECONDS)
	for tick in total:
		_drive(tick)
		await get_tree().physics_frame
		var player_now := signi(roundi(player().velocity.x / 30.0))
		if player_now != 0:
			if player_sign != 0 and player_now != player_sign:
				player_reversals += 1
			player_sign = player_now
		for hound in hounds:
			var s: Dictionary = stats[hound]
			var hunt := hound.hunt
			var navigating := hound.state_name() == &"HUNT" and hunt.is_navigating()
			var moved := absf(hound.global_position.x - s["last_x"])
			s["last_x"] = hound.global_position.x
			if navigating and hound.is_on_floor() and hunt.windup_progress() == 0.0 and not hunt.skidding and moved < 0.25:
				s["idle"] += 1
				s["worst_idle"] = maxi(s["worst_idle"], s["idle"])
			else:
				s["idle"] = 0
			var now := signi(roundi(hound.velocity.x / 30.0))
			if now != 0 and hound.is_on_floor():
				if s["sign"] != 0 and now != s["sign"]:
					s["reversals"] += 1
				s["sign"] = now
			if not navigating:
				s["navigating_since"] = -1
			elif s["navigating_since"] < 0:
				s["navigating_since"] = tick
				s["anchor"] = hound.global_position
				s["anchor_tick"] = tick
			if hound.global_position.distance_to(s["anchor"]) > STUCK_PX:
				s["anchor"] = hound.global_position
				s["anchor_tick"] = tick
			elif navigating and tick - s["anchor_tick"] >= ticks_for(STUCK_SECONDS) \
					and s["navigating_since"] <= s["anchor_tick"]:
				s["stuck"] += 1
				s["anchor_tick"] = tick
	await release_inputs()
	metric("player_reversals", player_reversals)
	for hound in hounds:
		var s: Dictionary = stats[hound]
		var label := _label(hound)
		var idle_seconds: float = s["worst_idle"] / float(Engine.physics_ticks_per_second)
		check(idle_seconds <= IDLE_LIMIT, "%s never stands idle on a route for more than %.2f s (worst %.3f s)"
				% [label, IDLE_LIMIT, idle_seconds])
		check(s["stuck"] == 0, "%s never stuck for %.0f s (%d times)" % [label, STUCK_SECONDS, s["stuck"]])
		check(s["reversals"] <= player_reversals * 2 + 6, "%s turns no more than the player makes it (%d turns, player %d)"
				% [label, s["reversals"], player_reversals])
		check(hound.plan_count > 0, "%s planned" % label)
		metric(label + "_worst_idle_s", snappedf(idle_seconds, 0.001))
		metric(label + "_reversals", s["reversals"])
		metric(label + "_stuck", s["stuck"])
		metric(label + "_plans", hound.plan_count)
		metric(label + "_avg_plan_us", roundi(hound.plan_usec / float(maxi(hound.plan_count, 1))))
	await _teardown(hounds)


func test_five_hounds_cost_little() -> void:
	var spots := [[HOUND, Vector2i(8, -2)], [HOUND, Vector2i(44, -2)], [RUNNER, Vector2i(12, -2)],
			[RUNNER, Vector2i(40, -2)], [LEAPER, Vector2i(30, -2)]]
	for setup in [["solo", {"lunge_range": 0.0}], ["pack", {"pack": &"cost"}]]:
		var label: String = setup[0]
		var hounds := await _setup(spots, setup[1])
		var sum := 0
		var worst := 0
		var ticks := ticks_for(COST_SECONDS)
		var draw_usec := 0
		var draw_worst := 0
		var seen := {}
		var draws := 0
		var over := 0
		var worst_states := ""
		for hound in hounds:
			seen[hound] = hound.route_line.draw_count
		for tick in ticks:
			_drive(tick)
			await get_tree().physics_frame
			var total := 0
			for hound in hounds:
				total += hound.tick_usec
				if hound.route_line.draw_count != seen[hound]:
					seen[hound] = hound.route_line.draw_count
					draws += 1
					draw_usec += hound.route_line.last_draw_usec
					draw_worst = maxi(draw_worst, hound.route_line.last_draw_usec)
			sum += total
			if total > 1000:
				over += 1
			if total > worst:
				worst = total
				worst_states = " ".join(hounds.map(func(hound: Hound) -> String:
					return "%s:%d" % [hound.state_name(), hound.tick_usec]))
		await release_inputs()
		var average := sum / float(ticks)
		check(average < 600.0, "%s: five hounds average under 0.6 ms per tick (%.1f us)" % [label, average])
		check(worst <= 8000, "%s: no tick over half a frame, 8 ms (worst %d us)" % [label, worst])
		var plans := 0
		var plan_usec := 0
		var plan_worst := 0
		var catches := 0
		for hound in hounds:
			plans += hound.plan_count
			plan_usec += hound.plan_usec
			plan_worst = maxi(plan_worst, hound.plan_worst_usec)
			catches += hound.catches
		metric(label + "_average_tick_us", snappedf(average, 0.1))
		metric(label + "_worst_tick_us", worst)
		metric(label + "_worst_tick_by_hound", worst_states)
		metric(label + "_ticks_over_1ms", over)
		metric(label + "_worst_plan_us", plan_worst)
		metric(label + "_plans_per_second", snappedf(plans / COST_SECONDS, 0.1))
		metric(label + "_average_plan_us", roundi(plan_usec / float(maxi(plans, 1))))
		metric(label + "_catches", catches)
		metric(label + "_route_draws", draws)
		metric(label + "_route_draw_us_per_tick", snappedf(draw_usec / float(ticks), 0.01))
		metric(label + "_route_draw_worst_us", draw_worst)
		await _teardown(hounds)


func test_back_asleep_at_its_post_after_the_player_dies() -> void:
	var current_level: Node = await load_level(LEVEL)
	_clear_enemies()
	await _hazards(false)
	var hound: Hound = load(HOUND).instantiate()
	hound.pack = &"guards"
	hound.lethal = false
	hound.lunge_range = 0.0
	hound.accent = Color(1.0, 0.4, 0.2)
	current_level.add_child(hound)
	var speed := hound.move_speed
	manager = current_level.get_node("Pathfinder")
	var finder := manager.get_pathfinder()
	var post := finder.standing_position(hound.get_movement_profile(), PLAYER_CELL + Vector2i(12, 0))
	hound.global_position = post
	hound.reset_physics_interpolation()
	manager.register_character(hound)
	GameManager.place_player_in_level(finder.cell_center(PLAYER_CELL), true)
	var level_manager := get_tree().get_first_node_in_group("level_manager")
	level_manager._store_initial_level_state()
	await wait_for(func() -> bool: return finder.is_ready_for(hound.get_movement_profile()), 5.0)
	hound.wake()
	var moved := await wait_for(func() -> bool: return hound.global_position.distance_to(post) > 48.0, 5.0)
	check(moved >= 0.0, "it leaves its post to hunt")
	player().die()
	await physics_frames(60)
	var found: Array[Hound] = []
	for node in get_tree().get_nodes_in_group(Hound.GROUP):
		if not node.is_queued_for_deletion():
			found.append(node)
	check(found.size() == 1, "one hound after the respawn (got %d)" % found.size())
	if found.size() == 1:
		var again := found[0]
		check(again != hound, "it is a new instance")
		check(again.state_name() == &"SLEEP", "it sleeps again (state %s)" % again.state_name())
		check(again.global_position.distance_to(post) < 2.0, "it is back at its post (%s, post %s)" % [again.global_position, post])
		check(again.pack == &"guards" and not again.lethal and again.lunge_range == 0.0, "its settings survive")
		check(again.accent.is_equal_approx(Color(1.0, 0.4, 0.2)), "its accent survives")
		check(again.move_speed == speed, "its speed survives")
		again.queue_free()
	await _hazards(true)


func _setup(entries: Array, exports: Dictionary) -> Array[Hound]:
	var current_level: Node = await load_level(LEVEL)
	_clear_enemies()
	manager = current_level.get_node("Pathfinder")
	manager.unregister_characters()
	var finder := manager.get_pathfinder()
	await _hazards(false)
	GameManager.place_player_in_level(finder.cell_center(PLAYER_CELL), true)
	await physics_frames(20)
	var hounds: Array[Hound] = []
	for entry in entries:
		var hound: Hound = load(entry[0]).instantiate()
		hound.lethal = false
		for key in exports:
			hound.set(key, exports[key])
		current_level.add_child(hound)
		hound.remove_from_group("storable")
		hound.global_position = finder.standing_position(hound.get_movement_profile(), entry[1])
		hound.reset_physics_interpolation()
		manager.register_character(hound)
		hounds.append(hound)
	await wait_for(func() -> bool:
		return hounds.all(func(hound: Hound) -> bool: return finder.is_ready_for(hound.get_movement_profile())), 10.0)
	for hound in hounds:
		hound.wake()
	await physics_frames(40)
	return hounds


func _teardown(hounds: Array[Hound]) -> void:
	for hound in hounds:
		if is_instance_valid(hound):
			hound.queue_free()
	await _hazards(true)


func _hazards(on: bool) -> void:
	var detector := player().get_node_or_null("HazardDetector") as Area2D
	if detector != null:
		detector.set_deferred("monitoring", on)
	await physics_frames(3)


func _clear_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()


func _drive(tick: int) -> void:
	var cycle := 0.0
	for part in SCRIPT:
		cycle += part[0]
	var t := fmod(tick / float(Engine.physics_ticks_per_second), cycle)
	var wanted: Array = []
	for part in SCRIPT:
		if t < part[0]:
			wanted = part[1]
			break
		t -= part[0]
	for action in [&"move_left", &"move_right", &"move_up"]:
		if action in wanted:
			if not Input.is_action_pressed(action):
				press(action)
		elif Input.is_action_pressed(action):
			release(action)


func _label(hound: Hound) -> String:
	return "%s@%d" % [hound.scene_file_path.get_file().get_basename(), roundi(hound.home.x)]
