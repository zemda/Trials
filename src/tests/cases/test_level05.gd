extends TrialsTest
## Level 5 "Breach": each set piece played from its checkpoint with the real input actions, then the whole run.

const LEVEL := "res://levels/level05/Level05.tscn"
const LAUNCHER := "res://levels/level05/level05_launcher.tscn"
const T := 16.0
const AIR_ACCEL := 300.0
const START_TICKS := 420
const A_TURNS := 2
const A_DEG := 35.0
const B_TURNS := 1
const B_DEG := 35.0
const FLIGHT_ROW := -111.0
const SAW_LEAD := 18
const SAW_MARGIN := 3.5
const ISLANDS := [[411.0, -110.0], [421.0, -107.0], [431.0, -104.0]]
const SPIDER_DROP := 6.0
const CHECKPOINT_CELLS := [Vector2(40.5, -12), Vector2(119.5, -3), Vector2(163.5, 16), Vector2(230.5, 16),
		Vector2(268.5, 16), Vector2(316.5, -18), Vector2(300.5, -45), Vector2(331.5, -92),
		Vector2(400.5, -112)]

var level: LevelManager
var deaths := 0
var loaded_at := 0
var trace := false


func _count_death() -> void:
	deaths += 1


func _begin() -> void:
	level = await load_level(LEVEL)
	loaded_at = Engine.get_physics_frames()
	deaths = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await _graphs_ready()


func _finish() -> void:
	await release_inputs()
	if player().player_death.is_connected(_count_death):
		player().player_death.disconnect(_count_death)


func _graphs_ready() -> void:
	var manager: PathfinderManager = level.get_node("Pathfinder")
	for i in 3600:
		var all_ready := true
		for enemy in get_tree().get_nodes_in_group("Enemies"):
			if enemy is Enemy and not manager.is_ready_for(enemy):
				all_ready = false
		if all_ready:
			return
		await get_tree().physics_frame


func _seconds(ticks: int) -> float:
	return float(ticks) / Engine.physics_ticks_per_second


func _ticks(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


## Checkpoints in the order the route reaches them.
func _checkpoints() -> Array:
	var found: Array = []
	for cell: Vector2 in CHECKPOINT_CELLS:
		var best: Node2D = null
		for checkpoint: Node2D in level.get_node("Checkpoints").get_children():
			if best == null or checkpoint.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T):
				best = checkpoint
		found.append(best)
	return found


## Touches checkpoint `index` (1-based), dies and waits for the respawn, so every object is back as a player retrying finds it.
func _respawn_at(index: int) -> void:
	await release_inputs()
	var checkpoint: Node2D = _checkpoints()[index - 1]
	await _until(func() -> bool: return checkpoint.checkpoint_activated.is_connected(level._on_checkpoint_activated), 120)
	for i in 120:
		player().teleport(checkpoint.global_position)
		player().velocity = Vector2.ZERO
		await physics_frames(1)
		if i >= 4 and level._current_checkpoint == checkpoint.get_path():
			break
	if level._current_checkpoint != checkpoint.get_path() and checkpoint._is_active:
		level._on_checkpoint_activated(checkpoint)
	check(level._current_checkpoint == checkpoint.get_path(), "checkpoint %d is taken" % index)
	player().die()
	await _wait_alive()
	await _graphs_ready()
	deaths = 0


func _wait_alive() -> void:
	for i in 600:
		await get_tree().physics_frame
		if not player().is_dead and not level._is_recreating_nodes:
			break
	await physics_frames(2)


func _trace() -> void:
	if not trace or Engine.get_physics_frames() % 4 != 0:
		return
	var parts := ["f%d p%s v%s %s" % [Engine.get_physics_frames(), _where(), player().velocity.round(), player().fsm.current_state.state_name]]
	for wisp: Wisp in _wisps():
		if wisp.global_position.distance_to(player().global_position) < 400.0:
			parts.append("wisp %s %s" % [(wisp.global_position / T).snapped(Vector2(0.1, 0.1)), _wisp_state(wisp)])
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Assasin and enemy.global_position.distance_to(player().global_position) < 400.0:
			parts.append("assassin %s %s" % [(enemy.global_position / T).snapped(Vector2(0.1, 0.1)), enemy.fsm.current_state.state_name])
	for trap in level.get_node("Traps").get_children():
		if absf(trap.global_position.x - player().global_position.x) > 120.0:
			continue
		if trap is Crusher:
			parts.append("K%.0f %d %.0f" % [trap.global_position.x / T, trap.state, trap.travel])
		elif trap is Pendulum:
			parts.append("O%.0f %s" % [trap.global_position.x / T, (trap.ball_position() / T).snapped(Vector2(0.1, 0.1))])
		elif trap is RailSaw:
			parts.append("saw %s" % (trap.blade_position() / T).snapped(Vector2(0.1, 0.1)))
	if level.has_node("Tide") and _tide().is_running():
		parts.append("tide %.1f" % (_tide().surface_y() / T))
	for spider in level.get_node("Enemies").get_children():
		if spider is Spider and spider.global_position.distance_to(player().global_position) < 300.0:
			parts.append("spider %s %d" % [(spider.global_position / T).snapped(Vector2(0.1, 0.1)), spider.state])
	for hound: Hound in _hounds():
		if hound.global_position.distance_to(player().global_position) < 600.0 and not hound.is_asleep():
			parts.append("%s %s %s" % [hound.name, (hound.global_position / T).snapped(Vector2(0.1, 0.1)), hound.state_name()])
	print("TRACE ", " | ".join(parts))


func _cell() -> Vector2:
	return Vector2(player().global_position.x / T, (player().global_position.y + 3.0) / T)


func _where() -> String:
	return "(%.1f, %.1f)" % [_cell().x, _cell().y]


func _hold(direction: int) -> void:
	if direction > 0:
		release("move_left")
		press("move_right")
	elif direction < 0:
		release("move_right")
		press("move_left")
	else:
		release("move_left")
		release("move_right")


func _jump() -> void:
	press("move_up")
	for i in 6:
		await physics_frames(1)
		if player().velocity.y < 0.0:
			break


func _release_jump_after_the_peak() -> void:
	if player().velocity.y > 0.0:
		release("move_up")


## Holds `direction` until `done` returns true; false on death or timeout.
func _until(done: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if done.call():
			return true
		await physics_frames(1)
		_trace()
		_release_jump_after_the_peak()
		if deaths > 0:
			return false
	return done.call()


func _run_to(cell_x: float, direction := 1, max_frames := 600) -> bool:
	_hold(direction)
	return await _until(func() -> bool: return (_cell().x - cell_x) * direction >= 0.0, max_frames)


func _run_and_jump_at(cell_x: float, direction := 1, max_frames := 600) -> bool:
	if not await _run_to(cell_x, direction, max_frames):
		return false
	await _jump()
	return deaths == 0


func _landed_on(row: float, min_x := -INF, max_x := INF) -> bool:
	return player().is_on_floor() and absf(_cell().y - row) < 0.25 and _cell().x >= min_x and _cell().x <= max_x \
			and not player()._is_in_knockback


func _until_landed(row: float, min_x := -INF, max_x := INF, max_frames := 400) -> bool:
	return await _until(func() -> bool: return _landed_on(row, min_x, max_x), max_frames)


func _stop(frames := 1) -> void:
	_hold(0)
	await physics_frames(frames)


func _wisps() -> Array:
	return level.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Wisp)


func _wisp_near(cell: Vector2) -> Wisp:
	var best: Wisp = null
	for wisp: Wisp in _wisps():
		if best == null or wisp.home.distance_to(cell * T) < best.home.distance_to(cell * T):
			best = wisp
	return best


func _wisp_state(wisp: Wisp) -> StringName:
	return wisp.fsm.current_state.state_name if is_instance_valid(wisp) else &""


func _hounds() -> Array:
	return get_tree().get_nodes_in_group(Hound.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _ropes() -> Array:
	return level.get_node("Ropes").get_children()


func _rope_near(cell: Vector2) -> Rope:
	var best: Rope = null
	for rope: Rope in _ropes():
		if best == null or rope.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T):
			best = rope
	return best


## Attach reacts to a fresh press, so it is pressed on every other frame near the rope.
func _grab(rope: Rope, max_frames := 120) -> bool:
	for i in max_frames:
		if i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		await physics_frames(1)
		_trace()
		_release_jump_after_the_peak()
		if rope.is_held():
			release("attach_rope")
			release("move_up")
			return true
		if deaths > 0 or (i > 5 and player().is_on_floor()):
			break
	release("attach_rope")
	return false


func _swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## Pumps with the swing and jumps off moving `direction` past release_deg, after `turns` reversals.
func _pump_and_let_go(rope: Rope, turns: int, release_deg: float, direction := 1, max_frames := 900, clear := func() -> bool: return true) -> bool:
	var turned := 0
	var last_sign := 0
	var previous := INF
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		if moving != 0:
			if last_sign != 0 and moving != last_sign:
				turned += 1
			last_sign = moving
		_hold(moving if moving != 0 else direction)
		var angle := _swing_angle(rope) * direction
		var below := absf(angle) < 90.0 and absf(previous) < 90.0
		if turned >= turns and moving == direction and below and previous < release_deg and angle >= release_deg and clear.call():
			press("jump_off_rope")
			_hold(direction)
			await physics_frames(1)
			release("jump_off_rope")
			return true
		previous = angle
		await physics_frames(1)
		_trace()
		if deaths > 0:
			return false
	return false


func _blocks_left(cells: Array) -> int:
	var left := 0
	for block in get_tree().get_nodes_in_group("cracked_blocks"):
		if not block.is_queued_for_deletion() and Vector2i((block.global_position / T).floor()) in cells:
			left += 1
	return left


## SP1: jump pit A, hop over the Wisp's first dash on the middle floor, cross pit B, wait at the door and hop when its aim locks.
func _play_lockout() -> bool:
	var wisp := _wisp_near(Vector2(27, -14))
	if not await _run_and_jump_at(8.4):
		return check(false, "lockout: jump pit A %s" % _where())
	if not await _until_landed(-12, 13.0, 21.9):
		return check(false, "lockout: land on the middle floor %s" % _where())
	await _stop()
	if not await _until(func() -> bool: return wisp.aim_locked, 120):
		return check(false, "lockout: the Wisp aims at the player on the middle floor (%s)" % _wisp_state(wisp))
	await _jump()
	if not await _until(func() -> bool: return _wisp_state(wisp) in [&"RECOVER", &"RETURN"], 120):
		return check(false, "lockout: the first dash is spent (%s)" % _wisp_state(wisp))
	if not await _until_landed(-12, 13.0, 21.9, 120):
		return check(false, "lockout: land back on the middle floor %s" % _where())
	if not await _run_and_jump_at(21.4):
		return check(false, "lockout: jump pit B %s" % _where())
	if not await _until_landed(-12, 27.0):
		return check(false, "lockout: land on the door ledge %s" % _where())
	if not await _run_to(36.3):
		return check(false, "lockout: reach the door %s" % _where())
	await _stop()
	if not await _until(func() -> bool: return wisp.aim_locked, 600):
		return check(false, "lockout: the Wisp aims at the player at the door (%s)" % _wisp_state(wisp))
	await _jump()
	var door := [Vector2i(37, -13), Vector2i(37, -14)]
	if not await _until(func() -> bool: return _blocks_left(door) == 0, 120):
		return check(false, "lockout: the dash breaks both door blocks (%d left)" % _blocks_left(door))
	await _until_landed(-12, 35.0, 38.0, 120)
	return await _run_to(39.0)


## SP2: drop past the den, take the high road over two spike pits, down the steps before the runner leaves its tunnel, rope over the chasm.
func _play_kennel() -> bool:
	_hold(1)
	if not await _until_landed(0, 56.0, 60.0, 300):
		return check(false, "kennel: drop to the hunting ground %s" % _where())
	await _jump()
	if not await _until_landed(-3, 60.0, 62.9, 120):
		return check(false, "kennel: up the first step %s" % _where())
	if not await _run_and_jump_at(61.0):
		return check(false, "kennel: jump to the high road %s" % _where())
	if not await _until_landed(-6, 63.0, 67.9, 120):
		return check(false, "kennel: land on the high road %s" % _where())
	if not await _run_and_jump_at(66.3):
		return check(false, "kennel: jump the first spike pit %s" % _where())
	if not await _until_landed(-6, 72.0, 78.9, 120):
		return check(false, "kennel: clear the first spike pit %s" % _where())
	if not await _run_and_jump_at(78.3):
		return check(false, "kennel: jump the second spike pit %s" % _where())
	if not await _until_landed(-6, 84.0, 91.9, 120):
		return check(false, "kennel: clear the second spike pit %s" % _where())
	if not await _until_landed(0, 95.0, 103.9, 200):
		return check(false, "kennel: down to the open ground %s" % _where())
	if not await _run_and_jump_at(102.7):
		return check(false, "kennel: jump at the rope %s" % _where())
	var rope := _rope_near(Vector2(108, -14))
	if not check(await _grab(rope), "kennel: the player catches the rope over the chasm %s" % _where()):
		return false
	if not await _pump_and_let_go(rope, 0, 30.0):
		return check(false, "kennel: let go of the rope %s" % _where())
	return await _until_landed(-3, 116.0, 130.0, 200)


func _demolition_floor() -> Array:
	var cells := []
	for row in [3, 4]:
		for x in range(150, 158):
			cells.append(Vector2i(x, row))
	return cells


## SP3: drop into the pit, let the Assassin blow the cracked floor open, steer over the hole.
func _play_demolition() -> bool:
	var floor_blocks := _demolition_floor()
	if not await _run_to(149.5, 1, 300):
		return check(false, "demolition: run to the pit %s" % _where())
	if not await _until_landed(3, 150.0, 162.0, 120):
		return check(false, "demolition: drop onto the cracked floor %s" % _where())
	await _stop()
	if not await _until(func() -> bool: return _blocks_left(floor_blocks) < floor_blocks.size(), 600):
		return check(false, "demolition: the Assassin blows the floor open %s" % _where())
	return check(await _fall_through_the_hole(), "demolition: fall through the hole into the gallery %s" % _where())


func _pit_assassin() -> Assasin:
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Assasin and enemy.global_position.x > 149.0 * T and enemy.global_position.x < 163.0 * T:
			return enemy
	return null


## Walks toward the middle of the hole whenever the player stands, until the gallery floor below.
func _fall_through_the_hole(max_frames := 400) -> bool:
	var holes := _demolition_holes(4)
	if holes.is_empty():
		holes = _demolition_holes(3)
	if holes.is_empty():
		return false
	var centre: float = (holes.min() + holes.max() + 1) / 2.0
	var steer := func() -> bool:
		if player().is_on_floor() and not player()._is_in_knockback:
			_hold(1 if _cell().x < centre - 0.3 else (-1 if _cell().x > centre + 0.3 else 0))
		return _landed_on(16, 149.0, 164.0)
	return await _until(steer, max_frames)


func _crusher_near(cell: Vector2) -> Crusher:
	var best: Crusher = null
	for trap in level.get_node("Traps").get_children():
		if trap is Crusher and (best == null or trap.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = trap
	return best


## Waits at wait_x until the crusher is lifting again with head room left, then runs under it to beyond_x.
func _pass_under(crusher: Crusher, wait_x: float, beyond_x: float) -> bool:
	if not await _run_to(wait_x):
		return false
	await _stop()
	var open := func() -> bool: return crusher.state == Crusher.State.RETURN and crusher.travel < 44.0
	if not await _until(open, 400):
		return check(false, "the crusher at %.0f lifts (%d)" % [crusher.global_position.x / T, crusher.state])
	return await _run_to(beyond_x)


## SP4 low road: two spike pits under the stalactites, then wait out both crushers.
func _play_gallery_low() -> bool:
	if not await _run_and_jump_at(165.8):
		return check(false, "gallery: jump the first pit %s" % _where())
	if not await _until_landed(16, 172.0, 182.0, 120):
		return check(false, "gallery: clear the first pit %s" % _where())
	if not await _run_and_jump_at(181.6):
		return check(false, "gallery: jump the spring and its pit %s" % _where())
	if not await _until_landed(16, 190.0, 197.0, 120):
		return check(false, "gallery: clear the spring pit %s" % _where())
	if not await _pass_under(_crusher_near(Vector2(200, 10)), 196.0, 203.0):
		return check(false, "gallery: under the first crusher %s" % _where())
	if not await _pass_under(_crusher_near(Vector2(211, 10)), 207.0, 214.0):
		return check(false, "gallery: under the second crusher %s" % _where())
	return await _run_to(229.0)


## SP4 fast route: walk off the pit edge onto the spring, up to the shelf, past the spiders, drop beyond the crushers.
func _play_gallery_high() -> bool:
	if not await _run_and_jump_at(165.8):
		return check(false, "gallery: jump the first pit %s" % _where())
	if not await _until_landed(16, 172.0, 182.0, 120):
		return check(false, "gallery: clear the first pit %s" % _where())
	_hold(1)
	if not await _until(func() -> bool: return player().velocity.y < -400.0, 120):
		return check(false, "gallery: the spring launches the player %s" % _where())
	if not await _until_landed(5, 187.0, 195.9, 120):
		return check(false, "gallery: land on the shelf %s" % _where())
	if not await _run_and_jump_at(194.8):
		return check(false, "gallery: jump the first shelf trench %s" % _where())
	if not await _until_landed(5, 201.0, 208.9, 120):
		return check(false, "gallery: clear the first shelf trench %s" % _where())
	if not await _run_and_jump_at(207.8):
		return check(false, "gallery: jump the second shelf trench %s" % _where())
	if not await _until_landed(5, 214.0, 224.9, 120):
		return check(false, "gallery: clear the second shelf trench %s" % _where())
	if not await _until_landed(16, 225.0, 232.0, 200):
		return check(false, "gallery: drop back to the low road %s" % _where())
	return await _run_to(229.0)


func _crushers_between(min_x: float, max_x: float) -> Array:
	var found: Array = level.get_node("Traps").get_children().filter(func(n: Node) -> bool:
		return n is Crusher and n.global_position.x / T >= min_x and n.global_position.x / T <= max_x)
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	return found


func _crusher_top(crusher: Crusher) -> float:
	return crusher.global_position.y + crusher.travel - crusher.pixel_size().y / 2.0


## Jumps and steers toward target_x until the player stands again.
func _hop_to(target_x: float, max_frames := 120) -> bool:
	await _jump()
	for i in max_frames:
		var dx := (target_x - _cell().x) * T
		var vx := player().velocity.x
		var braking := vx * absf(vx) / (2.0 * AIR_ACCEL)
		_hold(1 if dx - braking > 2.0 else (-1 if dx - braking < -2.0 else 0))
		await physics_frames(1)
		_trace()
		_release_jump_after_the_peak()
		if deaths > 0:
			return false
		if i > 3 and player().is_on_floor():
			_hold(0)
			return true
	return false


## SP5: hop from crusher to crusher while each one is resting or lifting and its back is not above reach.
func _play_press() -> bool:
	if not await _run_to(236.0):
		return false
	await _stop(20)
	var edge := 236.3
	for crusher: Crusher in _crushers_between(236.0, 266.0):
		var x: float = crusher.global_position.x / T
		var all_ready := func() -> bool:
			return crusher.state in [Crusher.State.REST, Crusher.State.RETURN, Crusher.State.IDLE] \
					and crusher.state_ticks() > 2 and _crusher_top(crusher) >= player().global_position.y + 3.0 - 48.0 \
					and player().is_on_floor()
		if not await _until(all_ready, 600):
			return check(false, "press: the crusher at %.0f comes within reach %s" % [x, _where()])
		if not await _run_to(edge, 1, 60) or not await _hop_to(x):
			return check(false, "press: hop onto the crusher at %.0f %s" % [x, _where()])
		edge = x + crusher.size.x / 2.0 - 0.4
	var ledge_ready := func() -> bool: return player().global_position.y + 3.0 - 256.0 > -44.0 and player().is_on_floor()
	if not await _until(ledge_ready, 600):
		return false
	if not await _run_to(edge, 1, 60) or not await _hop_to(268.0):
		return check(false, "press: hop to the far ledge %s" % _where())
	return check(_landed_on(16, 266.0, 271.0), "press: stand on the far ledge %s" % _where())


func _pendulum_near(cell: Vector2) -> Pendulum:
	var best: Pendulum = null
	for trap in level.get_node("Traps").get_children():
		if trap is Pendulum and (best == null or trap.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = trap
	return best


## The blade is on the far half of its gap and swinging back, so it passes under the jump.
func _blade_coming(pendulum: Pendulum) -> bool:
	var ball := pendulum.ball_position()
	var later := pendulum.global_position + Vector2(sin(pendulum.angle_at(pendulum._tick + 6.0)), cos(pendulum.angle_at(pendulum._tick + 6.0))) * pendulum.length
	return ball.x > pendulum.global_position.x + 30.0 and later.x < ball.x


## SP6: from ledge to pillar to pillar, jumping each gap as its blade swings back toward the player.
func _play_clockwork() -> bool:
	var stops := [[268.0, 270.4, 278.5, 273], [276.8, 281.4, 289.5, 284], [287.8, 292.4, 301.0, 295]]
	for hop in stops:
		if not await _run_to(hop[0], signi(roundi(hop[0] - _cell().x)) if absf(hop[0] - _cell().x) > 0.2 else 1, 120):
			return check(false, "clockwork: get set at %.1f %s" % [hop[0], _where()])
		await _stop(4)
		var blade := _pendulum_near(Vector2(hop[3], 10))
		if not await _until(func() -> bool: return _blade_coming(blade), 400):
			return check(false, "clockwork: the blade at %d swings back %s" % [hop[3], _where()])
		if not await _run_to(hop[1], 1, 60) or not await _hop_to(hop[2]):
			return check(false, "clockwork: jump the gap at %d %s" % [hop[3], _where()])
	if not check(_landed_on(16, 298.0, 312.0), "clockwork: land on the far ledge %s" % _where()):
		return false
	if not await _run_to(309.0):
		return false
	await _stop(4)
	var saw := _saw_near(Vector2(309, -1))
	var saw_clear := func() -> bool: return saw.blade_position().x < 306.9 * T and _saw_heading(saw) < 0.0
	if not await _until(saw_clear, 400):
		return check(false, "tower: the saw sweeps away %s" % _where())
	_hold(1)
	if not await _until(func() -> bool: return player().velocity.y < -600.0, 60):
		return check(false, "tower: the long spring launches %s" % _where())
	if not await _until(func() -> bool: return player().global_position.y + 3.0 < -18.0 * T - 4.0, 120):
		return check(false, "tower: rise above the flood ledge %s" % _where())
	_hold(0)
	return check(await _until_landed(-18, 312.5, 318.4, 200), "tower: land at the flood checkpoint %s" % _where())


func _stalactite_near(cell: Vector2) -> Stalactite:
	var best: Stalactite = null
	for trap in level.get_node("Traps").get_children():
		if trap is Stalactite and (best == null or trap.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = trap
	return best


func _saw_near(cell: Vector2) -> RailSaw:
	var best: RailSaw = null
	for trap in level.get_node("Traps").get_children():
		if trap is RailSaw and (best == null or trap.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = trap
	return best


func _saw_heading(saw: RailSaw) -> float:
	return saw.point_at_distance(saw.distance_at(saw._tick + 4.0)).x - saw.point_at_distance(saw.distance_at(float(saw._tick))).x


func _tide() -> Tide:
	return level.get_node("Tide")


## Walks onto the spring at spring_x, then steers the flight onto row target_row near target_x.
func _spring_hop(spring_x: float, target_x: float, target_row: float, max_frames := 200) -> bool:
	_hold(signi(roundi((spring_x + 0.5 - _cell().x) * 4.0)))
	if not await _until(func() -> bool: return player().velocity.y < -400.0, 120):
		return check(false, "the spring at %.0f launches the player %s" % [spring_x, _where()])
	for i in max_frames:
		var dx := (target_x - _cell().x) * T
		var vx := player().velocity.x
		var braking := vx * absf(vx) / (2.0 * AIR_ACCEL)
		_hold(1 if dx - braking > 3.0 else (-1 if dx - braking < -3.0 else 0))
		await physics_frames(1)
		_trace()
		if deaths > 0:
			return false
		if i > 5 and player().is_on_floor():
			_hold(0)
			return check(_landed_on(target_row, target_x - 5.0, target_x + 5.0), "land on row %.0f near %.0f %s" % [target_row, target_x, _where()])
	return false


## SP7: three tilted springs up the shaft (the first one timed past the saw), then left along the corridor to CP7.
func _play_rising() -> bool:
	var saw := _saw_near(Vector2(320, -30))
	if not await _until(func() -> bool: return saw.blade_position().x < 317.0 * T and _saw_heading(saw) < 0.0, 400):
		return check(false, "rising: the saw sweeps away %s" % _where())
	if not await _spring_hop(319.0, 330.5, -27):
		return check(false, "rising: first spring %s" % _where())
	if not await _spring_hop(333.0, 321.5, -36):
		return check(false, "rising: second spring %s" % _where())
	if not await _spring_hop(318.0, 331.0, -45):
		return check(false, "rising: third spring %s" % _where())
	if not await _run_and_jump_at(325.6, -1):
		return check(false, "rising: jump the gap %s" % _where())
	if not await _until_landed(-45, 312.0, 317.9, 120):
		return check(false, "rising: clear the gap %s" % _where())
	if not await _run_and_jump_at(312.6, -1):
		return check(false, "rising: jump the spikes %s" % _where())
	if not await _until_landed(-45, 296.0, 307.9, 120):
		return check(false, "rising: clear the spikes %s" % _where())
	return await _run_to(300.5, -1)


## The exit's handlers are cut off: the end screen opens a web page and breaks the shared player.
func _arm_the_exit() -> Array:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)
	var reached := [false]
	exit.body_entered.connect(func(body: Node2D) -> void: reached[0] = reached[0] or body == player())
	return reached


## SP8 up to the top corridor: four tilted springs past the Wisp.
func _play_breach_climb() -> bool:
	var hops := [[298.0, 308.5, -54], [311.0, 299.5, -63], [297.0, 308.5, -72], [311.0, 300.0, -81]]
	for hop in hops:
		if not await _spring_hop(hop[0], hop[1], hop[2]):
			return check(false, "breach: spring at %.0f %s" % [hop[0], _where()])
	return true


## SP8: jump the hole, pass under the crusher so it slams, back off and wait until it rests on the floor.
func _bait_the_crusher() -> Crusher:
	if not await _run_and_jump_at(304.6):
		check(false, "breach: jump the hole %s" % _where())
		return null
	if not await _until_landed(-81, 313.0, 315.7, 120):
		check(false, "breach: clear the hole %s" % _where())
		return null
	if not await _run_to(315.6) or not await _hop_to(322.0):
		check(false, "breach: hop over the tilted spring %s" % _where())
		return null
	if not await _until_landed(-81, 319.5, 325.5, 120):
		check(false, "breach: land past the tilted spring %s" % _where())
		return null
	var crusher := _crusher_near(Vector2(327, -92))
	if not await _run_to(326.0):
		return null
	_hold(-1)
	if not await _until(func() -> bool: return _cell().x < 324.6, 60):
		return null
	await _stop()
	if not await _until(func() -> bool: return crusher.state == Crusher.State.REST, 120):
		check(false, "breach: the crusher slams down (%d)" % crusher.state)
		return null
	return crusher


## SP8 safe ending: hop on the resting crusher's back and ride it up to the CP8 ledge.
func _play_breach_crusher() -> bool:
	var crusher := await _bait_the_crusher()
	if crusher == null:
		return false
	if not await _hop_to(327.5):
		return check(false, "breach: hop onto the crusher %s" % _where())
	if not await _until(func() -> bool: return crusher.state == Crusher.State.IDLE and crusher.state_ticks() > 2, 400):
		return check(false, "breach: ride the crusher to the top (%d) %s" % [crusher.state, _where()])
	_hold(1)
	if not check(await _until(func() -> bool: return _landed_on(-92, 330.0, 334.0), 120), "breach: step onto the CP8 ledge %s" % _where()):
		return false
	await _stop()
	return true


## SP8 fast ending: run into the long tilted spring, fly over the crusher and brake onto the CP8 ledge.
func _play_breach_spring() -> bool:
	if not await _run_and_jump_at(304.6):
		return check(false, "breach: jump the hole %s" % _where())
	if not await _until_landed(-81, 313.0, 317.9, 120):
		return check(false, "breach: clear the hole before the spring %s" % _where())
	return await _spring_hop(318.0, 332.0, -92)


func _saw_clear(saw: RailSaw) -> bool:
	var later := saw.point_at_distance(saw.distance_at(saw._tick + SAW_LEAD)) / T
	return absf(later.y - FLIGHT_ROW) > SAW_MARGIN


## SP9: jump off the ledge onto the long rope, pump, let go when the saw is out of the flight, catch the second rope, swing onto the landing.
func _play_skyhooks() -> bool:
	var rope_a := _rope_near(Vector2(343, -115))
	var rope_b := _rope_near(Vector2(372, -125))
	var saw := _saw_near(Vector2(364, -107))
	if not await _run_and_jump_at(334.4):
		return check(false, "skyhooks: jump at the first rope %s" % _where())
	if not check(await _grab(rope_a), "skyhooks: catch the first rope %s" % _where()):
		return false
	if not await _pump_and_let_go(rope_a, A_TURNS, A_DEG, 1, 900, _saw_clear.bind(saw)):
		return check(false, "skyhooks: let go of the first rope %s" % _where())
	if not await _until(func() -> bool: return not rope_a.is_in_reach(player()), 60):
		return check(false, "skyhooks: leave the first rope %s" % _where())
	if not check(await _grab(rope_b), "skyhooks: catch the second rope %s" % _where()):
		return false
	if not await _pump_and_let_go(rope_b, B_TURNS, B_DEG):
		return check(false, "skyhooks: let go of the second rope %s" % _where())
	if not await _until_landed(-112, 395.0, 406.9, 200):
		return check(false, "skyhooks: land on the CP9 platform %s" % _where())
	_hold(-1)
	await _until(func() -> bool: return absf(player().velocity.x) < 1.0 or _cell().x < 401.0, 60)
	await _stop()
	return true


func _spider_near(cell: Vector2) -> Spider:
	var best: Spider = null
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Spider and (best == null or enemy.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = enemy
	return best


func _gone_over_the_edge(spider: Spider, island: Array) -> bool:
	return spider.global_position.x > (island[0] + 5.0) * T and spider.global_position.y > island[1] * T + SPIDER_DROP


## SP10: leap island to island right after the next island's spider has gone over its far edge.
func _play_spider_islands() -> bool:
	var edge := 406.4
	for island: Array in ISLANDS:
		var spider := _spider_near(Vector2(island[0] + 2.0, island[1] + 1.0))
		if not await _until(_gone_over_the_edge.bind(spider, island), 400):
			return check(false, "spider islands: the spider at %.0f goes under %s" % [island[0], _where()])
		if not await _run_to(edge) or not await _hop_to(island[0] + 1.5):
			return check(false, "spider islands: leap to %.0f %s" % [island[0], _where()])
		if not check(_landed_on(island[1], island[0], island[0] + 4.9), "spider islands: land on the island at %.0f %s" % [island[0], _where()]):
			return false
		edge = island[0] + 4.4
	if not await _run_to(edge) or not await _hop_to(444.0):
		return check(false, "spider islands: leap to the exit platform %s" % _where())
	_hold(1)
	return check(_landed_on(-101, 441.0, 452.9), "spider islands: land on the exit platform %s" % _where())


func test_skyhooks_long_ropes_over_the_flood() -> void:
	await _begin()
	await _respawn_at(8)
	var started := Engine.get_physics_frames()
	check(await _play_skyhooks(), "the skyhooks are played through %s" % _where())
	check(deaths == 0, "no deaths on the skyhooks (%d)" % deaths)
	metric("skyhooks_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_spider_islands_into_the_exit() -> void:
	await _begin()
	await _respawn_at(9)
	var reached := _arm_the_exit()
	var started := Engine.get_physics_frames()
	check(await _play_spider_islands() and await _until(func() -> bool: return reached[0], 200), "the spider islands are played through into the exit %s" % _where())
	check(deaths == 0, "no deaths on the spider islands (%d)" % deaths)
	metric("spider_islands_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_breach_crusher_ride_and_the_spring_shortcut() -> void:
	await _begin()
	await _respawn_at(7)
	var started := Engine.get_physics_frames()
	var climbed := await _play_breach_climb()
	check(climbed and await _play_breach_crusher(), "the breach is played through on the crusher %s" % _where())
	check(deaths == 0, "no deaths on the crusher route (%d)" % deaths)
	var safe := _seconds(Engine.get_physics_frames() - started)
	await release_inputs()
	await _begin()
	await _respawn_at(7)
	started = Engine.get_physics_frames()
	climbed = await _play_breach_climb()
	check(climbed and await _play_breach_spring(), "the breach is played through on the tilted spring %s" % _where())
	check(deaths == 0, "no deaths on the spring route (%d)" % deaths)
	var fast := _seconds(Engine.get_physics_frames() - started)
	check(fast < safe - 1.0, "the tilted spring is faster than the crusher (%.2f vs %.2f s)" % [fast, safe])
	metric("breach_crusher_seconds", snappedf(safe, 0.01))
	metric("breach_spring_seconds", snappedf(fast, 0.01))
	await _finish()


func test_rising_spring_up_ahead_of_the_tide() -> void:
	await _begin()
	await _respawn_at(6)
	var started := Engine.get_physics_frames()
	check(await _play_rising(), "the rising is played through %s" % _where())
	check(deaths == 0, "no deaths in the rising (%d)" % deaths)
	check(_tide().is_running(), "the tide is rising")
	metric("rising_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_clockwork_jump_the_blades() -> void:
	await _begin()
	await _respawn_at(5)
	var started := Engine.get_physics_frames()
	check(await _play_clockwork(), "the clockwork is played through %s" % _where())
	check(deaths == 0, "no deaths in the clockwork (%d)" % deaths)
	metric("clockwork_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_press_ride_the_crushers() -> void:
	await _begin()
	await _respawn_at(4)
	var started := Engine.get_physics_frames()
	check(await _play_press(), "the press is played through %s" % _where())
	check(deaths == 0, "no deaths in the press (%d)" % deaths)
	metric("press_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_gallery_low_road_and_the_spring_shortcut() -> void:
	await _begin()
	await _respawn_at(3)
	var started := Engine.get_physics_frames()
	check(await _play_gallery_low(), "the gallery low road is played through %s" % _where())
	check(deaths == 0, "no deaths on the low road (%d)" % deaths)
	var low := _seconds(Engine.get_physics_frames() - started)
	await release_inputs()
	await _begin()
	await _respawn_at(3)
	started = Engine.get_physics_frames()
	check(await _play_gallery_high(), "the gallery shelf is played through %s" % _where())
	check(deaths == 0, "no deaths on the shelf (%d)" % deaths)
	var high := _seconds(Engine.get_physics_frames() - started)
	check(high < low - 1.0, "the shelf is faster than the low road (%.2f vs %.2f s)" % [high, low])
	metric("gallery_low_seconds", snappedf(low, 0.01))
	metric("gallery_high_seconds", snappedf(high, 0.01))
	await _finish()


func test_demolition_the_assassin_opens_the_floor() -> void:
	await _begin()
	await _respawn_at(2)
	var started := Engine.get_physics_frames()
	check(await _play_demolition(), "the demolition is played through %s" % _where())
	check(deaths == 0, "no deaths in the demolition (%d)" % deaths)
	metric("demolition_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func _demolition_holes(row: int) -> Array:
	var holes := []
	for cell: Vector2i in _demolition_floor():
		if cell.y == row and _blocks_left([cell]) == 0:
			holes.append(cell.x)
	return holes


## Waits at the edge until the Assassin has crossed the cracked floor below.
func _wait_for_the_assassin_below() -> bool:
	if not await _run_to(149.3, 1, 300):
		return false
	await _stop()
	return await _until(func() -> bool: return _pit_assassin() != null and _pit_assassin().global_position.x < 151.5 * T, 300)


func _demolition_from(spot: float) -> void:
	await _begin()
	await _respawn_at(2)
	if spot > 158.0:
		await _run_and_jump_at(149.4, 1, 300)
	else:
		check(await _wait_for_the_assassin_below(), "the Assassin crosses the cracked floor to the edge %s" % _where())
		await _hop_to(maxf(spot, 150.9))
	check(await _until_landed(3, 150.0, 162.0, 120), "drops onto the cracked floor %s" % _where())
	await _stop()
	var floor_blocks := _demolition_floor()
	var blast_x := [0.0]
	var opened := func() -> bool:
		if _pit_assassin() != null:
			blast_x[0] = _pit_assassin().global_position.x / T
		return _blocks_left(floor_blocks) < floor_blocks.size()
	check(await _until(opened, 600), "the Assassin blows the floor open (player at %s)" % _where())
	check(absf(blast_x[0] - spot) < 2.5, "the blast is where the player stands (at %.1f, player went to %.1f)" % [blast_x[0], spot])
	var top := _demolition_holes(3)
	var bottom := _demolition_holes(4)
	check(top.size() >= 4 and bottom.size() >= 2, "the hole is wide enough to fall through (rows 3/4: %s / %s)" % [top, bottom])
	check(await _fall_through_the_hole(), "falls through into the gallery %s" % _where())
	check(deaths == 0, "nobody dies in the demolition (%d)" % deaths)
	await _finish()


func test_demolition_opens_from_the_left_wall() -> void:
	await _demolition_from(150.4)


func test_demolition_opens_from_the_middle() -> void:
	await _demolition_from(154.0)


func test_demolition_opens_from_the_ledge() -> void:
	await _demolition_from(161.3)


func test_demolition_a_hop_at_the_blast_throws_you_out_and_back_down() -> void:
	await _begin()
	await _respawn_at(2)
	await _run_and_jump_at(149.4, 1, 300)
	var floor_blocks := _demolition_floor()
	var highest := 99.0
	var thrown := false
	for i in 600:
		await physics_frames(1)
		highest = minf(highest, _cell().y)
		thrown = _blocks_left(floor_blocks) < floor_blocks.size() and not player()._is_in_knockback and player().velocity.y > 0.0
		if thrown or deaths > 0:
			break
	release("move_up")
	check(thrown, "the Assassin blows the floor open while the player keeps hopping %s" % _where())
	check(highest < -3.0, "staging: the blast throws the hopping player above the rim of the pit (highest row %.2f)" % highest)
	check(await _fall_through_the_hole(), "walks back over the hole and falls into the gallery %s" % _where())
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await _finish()


func test_demolition_the_rims_above_the_pit_lead_back_down() -> void:
	await _begin()
	await _respawn_at(2)
	check(await _play_demolition(), "the demolition is played through %s" % _where())
	for spot: Vector2 in [Vector2(164.5, -3.0), Vector2(171.5, -8.0)]:
		_hold(0)
		for i in 6:
			player().teleport(Vector2(spot.x * T, spot.y * T - 3.0))
			player().velocity = Vector2.ZERO
			await physics_frames(1)
		check(await _until_landed(spot.y, spot.x - 1.0, spot.x + 1.0, 60), "stands on the rim at %s" % spot)
		check(await _fall_through_the_hole(), "from the rim at %s back down through the hole %s" % [spot, _where()])
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await _finish()


func test_demolition_the_assassin_cannot_leave_the_pit() -> void:
	await _begin()
	await _respawn_at(2)
	await _run_to(149.3, 1, 300)
	await _stop()
	await physics_frames(_ticks(8.0))
	var assassins: Array = level.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Assasin)
	var floor_blocks := _demolition_floor()
	check(assassins.size() == 1 or _blocks_left(floor_blocks) < floor_blocks.size(), "the Assassin never blows up with the floor still whole")
	if assassins.size() == 1:
		var cell: Vector2 = assassins[0].global_position / T
		check(cell.x > 150.0 and cell.x < 162.0 and cell.y > 0.0, "the Assassin is still in the pit (at %s)" % cell.snapped(Vector2(0.1, 0.1)))
	check(deaths == 0, "waiting at the edge is safe (%d)" % deaths)
	await _finish()


func test_demolition_the_pit_has_no_way_back_up() -> void:
	await _begin()
	await _respawn_at(2)
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Assasin and enemy.global_position.x > 150.0 * T and enemy.global_position.x < 162.0 * T:
			enemy.free()
	await _run_to(149.5, 1, 300)
	await _until_landed(3, 150.0, 162.0, 120)
	var best := 99.0
	for i in 8:
		_hold(-1)
		press("move_up")
		await physics_frames(20)
		release("move_up")
		_hold(1)
		await physics_frames(2)
		_hold(-1)
		await physics_frames(20)
		best = minf(best, _cell().y)
	check(best > -2.0, "jumping off the pit wall never reaches the corridor (highest row %.2f, corridor -3)" % best)
	await _finish()


func test_kennel_outrun_the_pack() -> void:
	await _begin()
	await _respawn_at(1)
	var started := Engine.get_physics_frames()
	check(await _play_kennel(), "the kennel is played through %s" % _where())
	check(deaths == 0, "no deaths in the kennel (%d)" % deaths)
	metric("kennel_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_lockout_the_wisp_rams_the_door_open() -> void:
	await _begin()
	var started := Engine.get_physics_frames()
	check(await _play_lockout(), "the lockout is played through %s" % _where())
	check(deaths == 0, "no deaths in the lockout (%d)" % deaths)
	metric("lockout_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func _count(type_check: Callable) -> int:
	var found := 0
	var stack: Array[Node] = [level]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if type_check.call(node):
			found += 1
		stack.append_array(node.get_children())
	return found


func test_structure() -> void:
	await _begin()
	check(level is LevelManager, "the root is a LevelManager")
	check(level.level_name == "Level 05", "level name (got '%s')" % level.level_name)
	check(level.next_level_path == "res://levels/level06/Level06.tscn", "Level 5 leads to %s" % level.next_level_path)
	var exit: Node = level.get_node_or_null("LevelDoneArea")
	check(exit != null and not exit.is_final_level, "its exit leads on")
	check(level.get_node("Checkpoints").get_child_count() == CHECKPOINT_CELLS.size(), "%d checkpoints" % CHECKPOINT_CELLS.size())
	for i in CHECKPOINT_CELLS.size():
		check(_checkpoints()[i].global_position.distance_to(CHECKPOINT_CELLS[i] * T) < 12.0, "checkpoint %d is where the route expects it" % (i + 1))
	check(level.get_node_or_null("Tide") is Tide, "the tide is a direct child of the level")
	var kinds := {
		"cracked blocks": func(n: Node) -> bool: return n is CrackedBlock,
		"springs": func(n: Node) -> bool: return n is Spring,
		"stalactites": func(n: Node) -> bool: return n is Stalactite,
		"crushers": func(n: Node) -> bool: return n is Crusher,
		"pendulums": func(n: Node) -> bool: return n is Pendulum,
		"rail saws": func(n: Node) -> bool: return n is RailSaw,
		"spiders": func(n: Node) -> bool: return n is Spider,
		"hounds": func(n: Node) -> bool: return n is Hound,
		"wisps": func(n: Node) -> bool: return n is Wisp,
		"assassins": func(n: Node) -> bool: return n is Assasin,
		"ropes": func(n: Node) -> bool: return n is Rope,
		"tide gates": func(n: Node) -> bool: return n is TideGate,
	}
	for kind: String in kinds:
		check(_count(kinds[kind]) > 0, "the level has %s" % kind)
	await _finish()


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await _begin()
	for i in range(1, CHECKPOINT_CELLS.size() + 1):
		await _respawn_at(i)
		var spot := player().global_position
		await physics_frames(_ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [i, deaths])
		check(player().global_position.distance_to(spot) < 8.0, "nothing moves the player off checkpoint %d" % i)
		if i == CHECKPOINT_CELLS.size():
			check(_tide().is_running(), "the tide rises again after a death at the last checkpoint")
	await _finish()


func test_objects_come_back_after_a_death() -> void:
	await _begin()
	var door := [Vector2i(37, -13), Vector2i(37, -14)]
	check(await _play_lockout(), "the lockout is played through %s" % _where())
	check(_blocks_left(door) == 0, "the Wisp broke the door")
	var dens: Array = _hounds().map(func(h: Hound) -> Vector2: return h.global_position)
	player().die()
	await _wait_alive()
	check(_blocks_left(door) == 2, "the door is whole again after a death (%d)" % _blocks_left(door))
	await _respawn_at(1)
	check(await _play_kennel(), "the kennel is played through %s" % _where())
	var awake := _hounds().filter(func(h: Hound) -> bool: return not h.is_asleep()).size()
	check(awake == dens.size(), "the whole pack woke up (%d of %d)" % [awake, dens.size()])
	player().die()
	await _wait_alive()
	check(_hounds().size() == dens.size(), "the pack is complete again (%d)" % _hounds().size())
	for hound: Hound in _hounds():
		var home: bool = dens.any(func(den: Vector2) -> bool: return hound.global_position.distance_to(den) < 8.0)
		check(hound.is_asleep() and home, "a hound sleeps in its den again after a death (at %s)" % (hound.global_position / T).round())
	await _respawn_at(2)
	check(await _play_demolition(), "the demolition is played through %s" % _where())
	var floor_blocks := _demolition_floor()
	player().die()
	await _wait_alive()
	check(_blocks_left(floor_blocks) == floor_blocks.size(), "the cracked floor is whole again (%d)" % _blocks_left(floor_blocks))
	check(_count(func(n: Node) -> bool: return n is Assasin) == 1, "the Assassin is back")
	await _respawn_at(3)
	var drop := _stalactite_near(Vector2(172, 9))
	await _run_and_jump_at(165.8)
	check(await _until(func() -> bool: return drop.state != Stalactite.State.HANGING, 120), "the first gallery stalactite drops")
	await _until(func() -> bool: return drop.state == Stalactite.State.BROKEN, 120)
	player().die()
	await _wait_alive()
	check(drop.state == Stalactite.State.HANGING and drop.tip().distance_to(drop.global_position + Vector2(0.0, Stalactite.SPRITE_SIZE.y)) < 1.0, "the stalactite hangs again after a death")
	await _respawn_at(7)
	check(await _play_breach_climb(), "the breach climb is played through %s" % _where())
	var crusher := await _bait_the_crusher()
	check(crusher != null, "the breach crusher slams")
	player().die()
	await _wait_alive()
	check(crusher != null and crusher.state == Crusher.State.IDLE and crusher.travel == 0.0, "the breach crusher waits at the top again after a death")
	await _finish()


func test_launcher_opens_level_5_without_recording_times() -> void:
	var launcher: Node = load(LAUNCHER).instantiate()
	get_tree().root.add_child(launcher)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == LEVEL, "the launcher opens Level 5 (got %s)" % get_tree().current_scene.scene_file_path)
	check(LeaderboardManager.was_skipped(), "a run started from the launcher records no times")
	await physics_frames(30)
	launcher.queue_free()
	LeaderboardManager.clear_skip_detection()


func test_full_run() -> void:
	await _begin()
	check(Engine.get_physics_frames() - loaded_at < START_TICKS, "the graphs are ready before the run starts (%d ticks)" % (Engine.get_physics_frames() - loaded_at))
	while Engine.get_physics_frames() - loaded_at < START_TICKS:
		await get_tree().physics_frame
	var reached := _arm_the_exit()
	var started := Engine.get_physics_frames()
	var done := check(await _play_lockout(), "full run: lockout")
	done = done and check(await _play_kennel(), "full run: kennel")
	done = done and check(await _play_demolition(), "full run: demolition")
	done = done and check(await _play_gallery_low(), "full run: gallery")
	done = done and check(await _play_press(), "full run: press")
	done = done and check(await _play_clockwork(), "full run: clockwork and tower")
	done = done and check(await _play_rising(), "full run: rising")
	done = done and check(await _play_breach_climb(), "full run: breach climb")
	done = done and check(await _play_breach_crusher(), "full run: crusher ride")
	done = done and check(await _play_skyhooks(), "full run: skyhooks")
	done = done and check(await _play_spider_islands(), "full run: spider islands")
	done = done and check(await _until(func() -> bool: return reached[0], 200), "full run: into the exit")
	check(deaths == 0, "full run without a death (%d)" % deaths)
	check(level._current_checkpoint == _checkpoints()[-1].get_path(), "the run took the last checkpoint on the way")
	metric("full_run_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()
