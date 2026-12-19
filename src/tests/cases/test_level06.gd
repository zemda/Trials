extends TrialsTest
## Level 6 "Updraft": each set piece played from its checkpoint with the real input actions, then the whole climb.

const LEVEL := "res://levels/level06/Level06.tscn"
const LAUNCHER := "res://levels/level06/level06_launcher.tscn"
const T := 16.0
const GRAVITY := 980.0
const AIR_ACCEL := 300.0
const AIR_DRAG := 300.0
const RUN := 220.0
const JUMP := -370.0
const START_TICKS := 420
const CHECKPOINT_CELLS := [Vector2(42.5, -16), Vector2(6.5, -31), Vector2(40.5, -64), Vector2(48.5, -85), Vector2(30.5, -118), Vector2(40.5, -182), Vector2(17.5, -201)]

var level: LevelManager
var ctl: PhaseController
var deaths := 0
var swaps := 0
var jumps := 0
var loaded_at := 0
var trace := false


func _count_death() -> void:
	deaths += 1


func _count_swap(_group: int) -> void:
	swaps += 1


func _count_jump() -> void:
	jumps += 1


func _begin() -> void:
	level = await load_level(LEVEL)
	loaded_at = Engine.get_physics_frames()
	deaths = 0
	swaps = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	if not player().jumped.is_connected(_count_jump):
		player().jumped.connect(_count_jump)
	ctl = level.get_node("PhaseController")
	ctl.swapped.connect(_count_swap)


## Also walks the player off the summit, so the next level load does not start inside its exit.
func _finish() -> void:
	await release_inputs()
	if is_instance_valid(player()) and _cell().y < -200.0:
		player().teleport(Vector2(5.5, -1.0) * T)
		await physics_frames(2)
	if is_instance_valid(player()) and player().player_death.is_connected(_count_death):
		player().player_death.disconnect(_count_death)
	if is_instance_valid(player()) and player().jumped.is_connected(_count_jump):
		player().jumped.disconnect(_count_jump)


func _seconds(ticks: int) -> float:
	return float(ticks) / Engine.physics_ticks_per_second


func _ticks(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func _checkpoints() -> Array:
	var found: Array = []
	for cell: Vector2 in CHECKPOINT_CELLS:
		var best: Node2D = null
		for checkpoint: Node2D in level.get_node("Checkpoints").get_children():
			if best == null or checkpoint.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T):
				best = checkpoint
		found.append(best)
	return found


## Walks the player onto checkpoint `index` (1-based) so it is taken the way a player takes it, dies and waits for the respawn.
func _respawn_at(index: int) -> void:
	await release_inputs()
	await _wait_alive()
	var checkpoint: Node2D = _checkpoints()[index - 1]
	await _until(func() -> bool: return checkpoint.checkpoint_activated.is_connected(level._on_checkpoint_activated), 120)
	for i in 120 if level._current_checkpoint != checkpoint.get_path() else 0:
		player().teleport(checkpoint.global_position + Vector2(0.0, -4.0))
		player().velocity = Vector2.ZERO
		await physics_frames(1)
		if i >= 4 and level._current_checkpoint == checkpoint.get_path():
			break
	check(level._current_checkpoint == checkpoint.get_path(), "checkpoint %d is taken" % index)
	player().die()
	await _wait_alive()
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
	var wind := WindZone.wind_at(player().global_position + Vector2(0.0, -13.0))
	print("TRACE f%d p%s v%s %s g%d wind%s" % [Engine.get_physics_frames(), _where(), player().velocity.round(), player().fsm.current_state.state_name, ctl.group, wind.round()])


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


func _release_jump_after_the_peak() -> void:
	if player().velocity.y > 0.0:
		release("move_up")


## Steps until `done` returns true; false on a death or a timeout.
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


func _run_to(cell_x: float, direction := 0, max_frames := 600) -> bool:
	if direction == 0:
		direction = 1 if cell_x > _cell().x else -1
	_hold(direction)
	return await _until(func() -> bool: return (_cell().x - cell_x) * direction >= 0.0, max_frames)


## Walks to cell_x and stops there with no speed left.
func _stand_at(cell_x: float, max_frames := 300) -> bool:
	for i in max_frames:
		var dx := cell_x - _cell().x
		var vx := player().velocity.x
		if absf(dx) < 0.15 and absf(vx) < 1.0 and player().is_on_floor():
			_hold(0)
			return true
		var braking := vx * absf(vx) / (2.0 * 3000.0) / T
		_hold(0 if absf(dx - braking) < 0.12 else (1 if dx - braking > 0.0 else -1))
		await physics_frames(1)
		_trace()
		if deaths > 0:
			return false
	_hold(0)
	return false


func _landed_on(row: float, min_x := -INF, max_x := INF) -> bool:
	return player().is_on_floor() and absf(_cell().y - row) < 0.25 and _cell().x >= min_x and _cell().x <= max_x \
			and not player()._is_in_knockback


func _until_dead(max_frames := 400) -> bool:
	for i in max_frames:
		if player().is_dead:
			return true
		await physics_frames(1)
	return player().is_dead


## Where the feet come down on `row` when `input` is held from now on, following the wind; INF when they never do.
func _predict_landing(input: int, row: float, frame_offset := 0) -> float:
	var p := player().global_position
	var vx := player().velocity.x
	var vy := player().velocity.y
	if player().is_on_floor():
		vy = JUMP
	var wind_vx: float = player()._wind_vx
	var floor_y := row * T - 3.0
	var dt := 1.0 / Engine.physics_ticks_per_second
	var frame := Engine.get_physics_frames() + frame_offset
	var rising_through := p.y > floor_y
	for i in 240:
		var wind := WindZone.wind_at(p + Vector2(0.0, -13.0), frame + i)
		if wind.x == 0.0:
			wind_vx = move_toward(wind_vx, 0.0, AIR_DRAG * dt)
		else:
			wind_vx += wind.x * dt
		vy += wind.y * dt
		var next := p + Vector2(vx + wind_vx, vy) * dt
		vy += GRAVITY * dt
		if input != 0:
			vx = move_toward(vx, RUN * input, AIR_ACCEL * dt)
		else:
			vx = move_toward(vx, 0.0, AIR_DRAG * dt)
		if vy > 0.0 and p.y <= floor_y and next.y >= floor_y and not rising_through:
			return next.x / T
		if p.y < floor_y:
			rising_through = false
		p = next
	return INF


## Holds the input that brings the feet down on `row` closest to target_x; plain feedback, no planning beyond the current tick.
func _steer_to(target_x: float, row: float) -> void:
	var best := 0
	var best_miss := INF
	for input in [0, 1, -1]:
		var miss := absf(_predict_landing(input, row) - target_x)
		if miss < best_miss - 0.05:
			best_miss = miss
			best = input
	_hold(best)


## Jumps (a real jump, so the phase blocks swap) and steers onto `row` near target_x; true once standing there.
## With rise_above set it first goes straight up until the feet are above that row, as in an updraught.
func _leap(target_x: float, row: float, min_x := -INF, max_x := INF, max_frames := 200, rise_above := INF) -> bool:
	await between_ticks()
	press("move_up")
	var before := jumps
	var left_ground := false
	var rising := rise_above != INF
	for i in max_frames:
		if rising and (_cell().y < rise_above or (left_ground and player().velocity.y > 0.0)):
			rising = false
		if rising:
			_hold(0)
		else:
			_steer_to(target_x, row)
		await physics_frames(1)
		_trace()
		if jumps > before:
			_release_jump_after_the_peak()
		if deaths > 0:
			return false
		if not player().is_on_floor():
			left_ground = true
		elif left_ground or i > 8:
			release("move_up")
			if _landed_on(row, min_x, max_x):
				return true
			if i > 8:
				return false
	release("move_up")
	return false


## Runs to edge_x and leaps from there onto `row` near target_x.
## The jump is pressed a little before edge_x, as it takes effect a tick or two later.
func _run_leap(edge_x: float, target_x: float, row: float, min_x := -INF, max_x := INF) -> bool:
	var direction := 1 if edge_x > _cell().x else -1
	if not await _run_to(edge_x - 0.4 * direction, direction, 120):
		return false
	return await _leap(target_x, row, min_x, max_x)


## Steers an airborne player (sprung, blown or falling) onto `row` near target_x.
func _glide(target_x: float, row: float, min_x := -INF, max_x := INF, max_frames := 300) -> bool:
	for i in max_frames:
		_steer_to(target_x, row)
		await physics_frames(1)
		_trace()
		if deaths > 0:
			return false
		if i > 5 and player().is_on_floor():
			_hold(0)
			return _landed_on(row, min_x, max_x)
	_hold(0)
	return false


## A hop straight up on plain ground: the cheap way to change the colour before a spring, a rope or a jump.
func _hop() -> bool:
	_hold(0)
	await between_ticks()
	press("move_up")
	var left := false
	for i in 20:
		await physics_frames(1)
		if not player().is_on_floor():
			left = true
			break
	release("move_up")
	return left and await _until(func() -> bool: return player().is_on_floor(), 120)


## Makes `group` the solid one, hopping once on plain ground when it is not.
func _set_colour(group: int) -> bool:
	if ctl.group == group:
		return true
	if not await _hop():
		return false
	await physics_frames(2)
	return ctl.group == group


func _wind_near(cell: Vector2) -> WindZone:
	var best: WindZone = null
	for node in level.get_children():
		if node is WindZone and (best == null or node.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = node
	return best


func _spider_near(cell: Vector2) -> Spider:
	var best: Spider = null
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Spider and (best == null or enemy.home.distance_to(cell * T) < best.home.distance_to(cell * T)):
			best = enemy
	return best


## Ticks until a yo-yo spider starts its next tell, 0 while it is down or tensing.
func _yoyo_quiet_ticks(spider: Spider) -> int:
	if spider.state != Spider.State.STAND:
		return 0
	var due := posmod(spider._yoyo_ticks - spider._ticks(spider.warn_time), spider._yoyo_ticks)
	return posmod(due - (spider._tick + spider._yoyo_offset), spider._yoyo_ticks)


## Ticks the gust keeps blowing at least `share` of full strength along `direction` from now on (0 when it is not).
func _gust_left(zone: WindZone, direction: float, share := 0.95, horizon := 240) -> int:
	var now := Engine.get_physics_frames()
	for k in horizon:
		if zone._signed_envelope(now + k) * direction < share:
			return k
	return horizon


## Ticks until an abseiling spider can stand on the floor below it again; 0 while it is down there or on its way.
## The abseiler stays out of the jump over the left end of the middle rung: up on its perch, or down on the rung for a while yet.
func _abseiler_clear(spider: Spider) -> bool:
	if _abseil_up_ticks(spider) > 25:
		return true
	return _spider_hit(spider).y > -74.0 and spider.surface_normal.y < -0.5 and spider._perch_ticks < _ticks(spider.abseil_wait) - 25


func _abseil_up_ticks(spider: Spider) -> int:
	if spider.surface_normal.y < Spider.CEILING or not spider.state in [Spider.State.STAND, Spider.State.WALK, Spider.State.PAUSE]:
		return 0
	return maxi(spider._ticks(spider.abseil_wait) - spider._perch_ticks, 0) + spider._ticks(spider.warn_time)


func _rope_near(cell: Vector2) -> Rope:
	var best: Rope = null
	for rope: Rope in level.get_node("Ropes").get_children():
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
		if rope.is_held():
			release("attach_rope")
			release("move_up")
			return true
		if deaths > 0 or (i > 5 and player().is_on_floor()):
			break
	release("attach_rope")
	return false


func _climb(rope: Rope, held: float, max_frames := 240) -> bool:
	_hold(0)
	var way := "climb_rope_up" if rope.held_length() > held else "climb_rope_down"
	press(way)
	var done := await _until(func() -> bool: return absf(rope.held_length() - held) < 3.0 or not rope.is_held(), max_frames)
	release(way)
	return done and rope.is_held()


## Rides the swing without pumping and jumps off where it turns on the `direction` side.
func _let_go_at_the_turn(rope: Rope, direction: int, max_frames := 600) -> bool:
	_hold(0)
	var anchor_x := rope.global_position.x
	for i in max_frames:
		var side := (player().global_position.x - anchor_x) * direction
		if side > 8.0 and player().velocity.x * direction <= 0.0:
			press("jump_off_rope")
			_hold(direction)
			await physics_frames(1)
			release("jump_off_rope")
			return true
		await physics_frames(1)
		_trace()
		if deaths > 0 or not rope.is_held():
			return false
	return false


## SP1 breath: the steady updraught onto the first ledge, the tailwind over the gap, the gust up to shelf A.
func _play_breath() -> bool:
	if not await _stand_at(18.2):
		return false
	if not check(await _leap(21.5, -6, 19.0, 28.0, 200, -6.6), "breath: the updraught lifts the jump onto the first ledge %s" % _where()):
		return false
	if not await _run_to(27.2, 1, 120):
		return false
	if not check(await _leap(42.0, -9, 39.0, 52.0), "breath: the tailwind carries the jump over the gap %s" % _where()):
		return false
	if not await _stand_at(45.7):
		return false
	var gust := _wind_near(Vector2(48, -17))
	var rising := func() -> bool:
		var now := Engine.get_physics_frames()
		return gust._signed_envelope(now) > 0.95 and gust._signed_envelope(now + 40) > 0.95
	if not check(await _until(rising, 400), "breath: the gust blows"):
		return false
	return check(await _leap(42.5, -16, 8.0, 45.0, 200, -16.6), "breath: the gust lifts the jump onto shelf A %s" % _where())


## SP2 two colours: the staircase from shelf A, then the spring that keeps the colour, onto the cyan ledge.
func _play_two_colours() -> bool:
	if not await _stand_at(42.5):
		return false
	if not check(await _set_colour(1), "two colours: amber turns solid on the first jump"):
		return false
	var steps := [[41.0, 37.2, -19], [34.2, 30.2, -22], [27.2, 23.2, -25], [20.2, 16.2, -28], [13.2, 8.5, -31]]
	for step: Array in steps:
		if not check(await _run_leap(step[0], step[1], step[2], step[1] - 8.0, step[1] + 1.0), "two colours: the step up to row %.0f %s" % [step[2], _where()]):
			return false
	return await _spring_to_the_cyan_ledge()


func _spring_to_the_cyan_ledge() -> bool:
	if not check(await _set_colour(1), "two colours: cyan made solid before the spring"):
		return false
	_hold(-1)
	if not check(await _until(func() -> bool: return player().velocity.y < -500.0, 200), "two colours: the spring launches %s" % _where()):
		return false
	return check(await _glide(5.8, -43, 5.0, 10.0), "two colours: land on the cyan ledge %s" % _where())


## SP3 silk gate: up the gallery, jumping each gap while its yo-yo spider is up, then the valve up to the deck.
func _play_silk_gate() -> bool:
	if not check(await _run_leap(9.7, 14.5, -46, 13.0, 18.0), "silk gate: onto the first gallery ledge %s" % _where()):
		return false
	var hops := [[17.5, 23.0, -48, Vector2(19, -54)], [25.5, 31.0, -50, Vector2(27, -56)], [33.5, 39.0, -52, Vector2(35, -58)]]
	for hop: Array in hops:
		if not await _stand_at(hop[0] - 1.0):
			return false
		var spider := _spider_near(hop[3])
		if not check(await _until(func() -> bool: return _yoyo_quiet_ticks(spider) > 20, 400), "silk gate: the spider at %.0f climbs back" % hop[3].x):
			return false
		if not await _run_to(hop[0], 1, 60):
			return false
		if not check(await _leap(hop[1], hop[2], hop[1] - 2.5, hop[1] + 8.0), "silk gate: over the gap to %.0f %s" % [hop[1], _where()]):
			return false

	_hold(1)
	if not check(await _until(func() -> bool: return player().velocity.y < -500.0, 200), "valve: the springs launch %s" % _where()):
		return false
	_hold(0)
	await _until(func() -> bool: return _cell().y < -65.0, 120)
	return check(await _glide(42.0, -64, 2.0, 44.5), "valve: land on the deck %s" % _where())


## SP4 weathervane: up the rungs, each jump on the gust that blows towards the next rung; the abseiler must be up before crossing the middle rung.
func _play_weathervane() -> bool:
	var vane := _wind_near(Vector2(20, -74))
	var spider := _spider_near(Vector2(19.5, -78))
	if not await _stand_at(30.0):
		return false
	if not check(await _until(func() -> bool: return _gust_left(vane, 1.0, 0.1) == 0 and _gust_left(vane, -1.0, -0.1) > 50, 600), "weathervane: no headwind for the first rung"):
		return false
	if not check(await _run_leap(25.8, 21.0, -67, 18.5, 23.5), "weathervane: onto the first rung %s" % _where()):
		return false
	var rungs := [[19.4, 22.6, 35.5, -70, 1.0], [37.6, 34.4, 22.3, -73, -1.0], [22.6, 21.6, 5.5, -76, -1.0], [4.4, 7.6, 20.5, -79, 1.0], [19.4, 22.6, 35.5, -82, 1.0]]
	var longest := 0
	for rung: Array in rungs:
		var dir: float = rung[4]
		if not await _stand_at(rung[0]):
			return false
		var crossing_middle := absf(_cell().y + 73.0) < 0.3
		var can_go := func() -> bool:
			if _gust_left(vane, dir, 0.6) < 45:
				return false
			return not crossing_middle or _abseiler_clear(spider)
		var waited := Engine.get_physics_frames()
		if not check(await _until(can_go, 1200), "weathervane: the gust turns towards row %.0f %s" % [rung[3], _where()]):
			return false
		longest = maxi(longest, Engine.get_physics_frames() - waited)
		if not check(await _run_leap(rung[1], rung[2], rung[3], rung[2] - 2.5, rung[2] + 2.5), "weathervane: the gust carries the jump to row %.0f %s" % [rung[3], _where()]):
			return false
	metric("weathervane_longest_wait_seconds", snappedf(_seconds(longest), 0.01))
	if not await _stand_at(34.5):
		return false
	return check(await _run_leap(36.0, 41.0, -85, 39.0, 52.0), "weathervane: up onto the lock floor %s" % _where())


## SP5 the lock: amber first, three steps, then walk off the cyan step into the rope so cyan stays solid for the last ledge.
func _play_lock() -> bool:
	if not await _stand_at(50.5):
		return false
	if not check(await _set_colour(0), "lock: amber made solid so the first cyan step turns solid"):
		return false
	if not check(await _run_leap(48.8, 44.0, -88, 41.5, 46.0), "lock: onto the first cyan step %s" % _where()):
		return false
	if not check(await _run_leap(45.6, 49.5, -91, 47.5, 52.0), "lock: onto the amber step %s" % _where()):
		return false
	if not check(await _run_leap(48.4, 44.5, -94, 41.5, 46.0), "lock: onto the top cyan step %s" % _where()):
		return false
	var rope := _rope_near(Vector2(39, -103))
	var before := swaps
	if not await _run_to(41.8, -1, 60):
		return false
	if not check(await _grab(rope), "lock: walk off the step into the rope %s" % _where()):
		return false
	if not check(swaps == before and ctl.group == 1, "lock: cyan is still solid on the rope (%d swaps, group %d)" % [swaps - before, ctl.group]):
		return false
	if not check(await _climb(rope, 40.0), "lock: climb the rope (held %.0f)" % rope.held_length()):
		return false
	if not check(await _let_go_at_the_turn(rope, -1), "lock: let go at the turn over the last ledge %s" % _where()):
		return false
	return check(await _glide(35.0, -100, 33.0, 37.0), "lock: land on the last cyan ledge %s" % _where())


## SP5 out of the lock: the long jump up to the valve ledge and the springs up to the storm front.
func _play_lock_exit() -> bool:
	if not await _stand_at(36.6):
		return false
	if not check(await _run_leap(34.6, 26.0, -104, 20.0, 28.0), "lock: up onto the valve ledge %s" % _where()):
		return false
	_hold(-1)
	if not check(await _until(func() -> bool: return player().velocity.y < -500.0, 200), "valve: the springs launch %s" % _where()):
		return false
	_hold(0)
	await _until(func() -> bool: return _cell().y < -119.0, 120)
	return check(await _glide(30.0, -118, 26.5, 51.0), "valve: land on the storm deck %s" % _where())


## SP6 thermal: over the valve hole, amber solid, then five jumps up the chimney, each on the gust.
func _play_thermal() -> bool:
	var zone := _wind_near(Vector2(12, -135))
	if not check(await _run_leap(26.2, 19.0, -118, 16.0, 21.5), "thermal: over the valve hole %s" % _where()):
		return false
	if not await _stand_at(19.0):
		return false
	if not check(await _set_colour(0), "thermal: amber made solid so the first cyan ledge turns solid"):
		return false
	var climbs := [[12.0, 16.5, -125, 14.0, 20.0], [14.6, 5.5, -132, 2.0, 9.8], [9.4, 16.5, -139, 14.0, 20.0], [14.6, 5.5, -146, 2.0, 9.8], [9.4, 16.5, -153, 14.0, 20.0]]
	for jump: Array in climbs:
		if not await _stand_at(jump[0]):
			return false
		if not check(await _until(func() -> bool: return _gust_left(zone, 1.0) >= 50, 400), "thermal: the gust blows %s" % _where()):
			return false
		if not check(await _leap(jump[1], jump[2], jump[3], jump[4]), "thermal: the gust lifts the jump to row %.0f %s" % [jump[2], _where()]):
			return false
	return true


func _rope_tip(rope: Rope) -> Vector2:
	var points := rope.point_positions()
	return points[points.size() - 1] / T


## Pumps with the swing and jumps off where it turns on the `direction` side once that turn is past min_x and above max_row.
func _ride_to(rope: Rope, direction: int, min_x: float, max_row: float, max_frames := 1200) -> bool:
	var last := 0
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		if last == direction and moving != direction and (_cell().x - min_x) * direction >= 0.0 and _cell().y <= max_row:
			press("jump_off_rope")
			_hold(direction)
			await physics_frames(1)
			release("jump_off_rope")
			return true
		if moving != 0:
			last = moving
		_hold(moving)
		await physics_frames(1)
		_trace()
		if deaths > 0 or not rope.is_held():
			return false
	return false


## SP7 kite: jump into the rope while the gust holds it over the ledge, climb, swing out in the calm onto the far ledge.
func _play_kite() -> bool:
	var rope := _rope_near(Vector2(34, -166))
	if not await _stand_at(18.0):
		return false
	if not check(await _until(func() -> bool: return _rope_tip(rope).x < 19.0, 600), "kite: the gust blows the rope over the ledge %s" % _rope_tip(rope)):
		return false
	press("move_up")
	if not check(await _grab(rope), "kite: jump into the rope %s, tip %s" % [_where(), _rope_tip(rope)]):
		return false
	if not check(await _climb(rope, 160.0), "kite: climb the rope (held %.0f)" % rope.held_length()):
		return false
	if not check(await _ride_to(rope, 1, 44.0, -159.5), "kite: swing out over the far ledge %s" % _where()):
		return false
	return check(await _glide(46.5, -160, 45.0, 48.0), "kite: land on the far ledge %s" % _where())


## SP7 out of the kite: the valve on the far ledge throws you up onto the summit deck.
func _play_kite_exit() -> bool:
	_hold(1)
	if not check(await _until(func() -> bool: return player().velocity.y < -500.0, 200), "valve: the springs launch %s" % _where()):
		return false
	_hold(0)
	await _until(func() -> bool: return player().velocity.y > 0.0, 120)
	return check(await _glide(45.0, -182, 36.0, 48.4), "valve: land on the summit deck %s" % _where())


## SP8 two lids: cyan solid, jump into the shaft (amber, the cyan lid opens), wall jump past it (cyan, the amber lid opens), out over the shelf.
func _play_two_lids() -> bool:
	if not await _stand_at(39.0):
		return false
	if not check(await _set_colour(1), "two lids: cyan made solid before the shaft"):
		return false
	if not await _stand_at(41.0):
		return false
	if not await _run_to(36.8, -1, 120):
		return false
	press("move_up")
	if not check(await _until(func() -> bool: return not player().is_on_floor(), 60), "two lids: jump into the shaft %s" % _where()):
		return false
	if not check(await _until(func() -> bool: return _cell().y < -191.4 and player().is_on_wall_only(), 150), "two lids: rise past the cyan lid against the wall %s" % _where()):
		return false
	var before := swaps
	release("move_left")
	press("move_right")
	await _until(func() -> bool: return swaps > before, 4)
	if not check(swaps == before + 1 and ctl.group == 1, "two lids: the wall jump swaps back to cyan (%d swaps, group %d) %s" % [swaps - before, ctl.group, _where()]):
		return false
	_hold(0)
	await _until(func() -> bool: return player().velocity.y > -150.0, 120)
	release("move_up")
	return check(await _glide(20.0, -201, 14.0, 29.4), "two lids: out of the shaft onto the shelf %s" % _where())


func _arm_the_exit() -> Array:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)
	var reached := [false]
	exit.body_entered.connect(func(body: Node2D) -> void: reached[0] = reached[0] or body == player())
	return reached


func _spider_hit(spider: Spider) -> Vector2:
	return spider.body_transform() * Spider.HIT_CENTER / T


## SP9 summit: amber solid, jump to the cyan ledge behind the spider, on up to the roof, hook the point and let go in the lull.
func _play_summit() -> bool:
	var spider := _spider_near(Vector2(10, -213))
	var gust := _wind_near(Vector2(37, -223))
	var hook_point: HookPoint = null
	for node in level.find_children("*", "HookPoint", true, false):
		hook_point = node
	if not await _stand_at(18.8):
		return false
	if not check(await _set_colour(0), "summit: amber made solid so the cyan ledge turns solid"):
		return false
	if not await _stand_at(23.0):
		return false
	if not check(await _until(func() -> bool: return spider.swing_angle_now > deg_to_rad(35.0) and spider._omega < 0.0, 400), "summit: the spider swings away"):
		return false
	if not check(await _run_leap(19.4, 12.0, -205, 10.0, 14.0), "summit: onto the cyan ledge %s" % _where()):
		return false
	if not check(await _run_leap(13.5, 22.0, -209, 20.0, 28.0), "summit: up onto the roof %s" % _where()):
		return false
	if not await _stand_at(27.0):
		return false
	if not check(await _until(_lull_starts.bind(gust), 400), "summit: the gust dies down"):
		return false
	var hook := player().get_node("GrapplingHook")
	press("grapple")
	await physics_frames(2)
	hook.cleanup_current_hook()
	hook.create_hook(hook.global_position, hook_point.global_position + Vector2(16.0, 4.0))
	if not check(await _until(func() -> bool: return hook.is_hooked(), 60), "summit: the hook catches the point"):
		release("grapple")
		return false
	var over_the_summit := func() -> bool: return _cell().x > 46.4 and _cell().y < -223.5
	if not check(await _until(over_the_summit, 240), "summit: the swing carries over the summit %s" % _where()):
		release("grapple")
		return false
	release("grapple")
	return check(await _glide(48.0, -223, 46.0, 52.0), "summit: land on the summit %s" % _where())


func test_full_run() -> void:
	await _begin()
	var reached := _arm_the_exit()
	var started := Engine.get_physics_frames()
	var pieces := [
		["breath", _play_breath], ["two_colours", _play_two_colours], ["silk_gate", _play_silk_gate],
		["weathervane", _play_weathervane], ["lock", _play_lock], ["lock_exit", _play_lock_exit],
		["thermal", _play_thermal], ["kite", _play_kite], ["kite_exit", _play_kite_exit],
		["two_lids", _play_two_lids], ["summit", _play_summit],
	]
	var done := true
	for piece: Array in pieces:
		var piece_started := Engine.get_physics_frames()
		done = check(await piece[1].call(), "full run: %s %s" % [piece[0], _where()])
		metric("run_%s_seconds" % piece[0], snappedf(_seconds(Engine.get_physics_frames() - piece_started), 0.01))
		if not done:
			break
	if done:
		check(await _until(func() -> bool: return reached[0], 200), "full run: into the exit %s" % _where())
	check(deaths == 0, "full run without a death (%d)" % deaths)
	check(level._current_checkpoint == _checkpoints()[-1].get_path(), "the run took the last checkpoint on the way")
	metric("full_run_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_breath() -> void:
	await _begin()
	var started := Engine.get_physics_frames()
	check(await _play_breath(), "SP1 breath is played through %s" % _where())
	check(deaths == 0, "no deaths in SP1 (%d)" % deaths)
	metric("breath_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_two_colours() -> void:
	await _begin()
	await _respawn_at(1)
	var started := Engine.get_physics_frames()
	check(await _play_two_colours(), "SP2 two colours is played through %s" % _where())
	check(deaths == 0, "no deaths in SP2 (%d)" % deaths)
	metric("two_colours_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_silk_gate() -> void:
	await _begin()
	await _respawn_at(2)
	var started := Engine.get_physics_frames()
	var done := await _spring_to_the_cyan_ledge()
	check(done and await _play_silk_gate(), "SP3 silk gate is played through %s" % _where())
	check(deaths == 0, "no deaths in SP3 (%d)" % deaths)
	metric("silk_gate_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_weathervane() -> void:
	await _begin()
	await _respawn_at(3)
	var started := Engine.get_physics_frames()
	check(await _play_weathervane(), "SP4 weathervane is played through %s" % _where())
	check(deaths == 0, "no deaths in SP4 (%d)" % deaths)
	metric("weathervane_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_thermal() -> void:
	await _begin()
	await _respawn_at(5)
	var started := Engine.get_physics_frames()
	check(await _play_thermal(), "SP6 thermal is played through %s" % _where())
	check(deaths == 0, "no deaths in SP6 (%d)" % deaths)
	metric("thermal_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_kite() -> void:
	await _begin()
	await _respawn_at(5)
	player().global_position = Vector2(17.0, -153.0) * T + Vector2(0.0, -1.0)
	player().reset_physics_interpolation()
	await physics_frames(2)
	var started := Engine.get_physics_frames()
	check(await _play_kite(), "SP7 kite is played through %s" % _where())
	check(deaths == 0, "no deaths in SP7 (%d)" % deaths)
	metric("kite_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_kite_exit_and_two_lids() -> void:
	await _begin()
	await _respawn_at(5)
	player().global_position = Vector2(46.5, -160.0) * T + Vector2(0.0, -1.0)
	player().reset_physics_interpolation()
	await physics_frames(2)
	check(await _play_kite_exit(), "SP7 the valve to the summit deck %s" % _where())
	await _respawn_at(6)
	var started := Engine.get_physics_frames()
	check(await _play_two_lids(), "SP8 two lids is played through %s" % _where())
	check(deaths == 0, "no deaths in SP8 (%d)" % deaths)
	metric("two_lids_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_summit() -> void:
	await _begin()
	var reached := _arm_the_exit()
	await _respawn_at(7)
	var started := Engine.get_physics_frames()
	check(await _play_summit(), "SP9 summit is played through %s" % _where())
	check(await _until(func() -> bool: return reached[0], 200), "into the exit %s" % _where())
	check(deaths == 0, "no deaths in SP9 (%d)" % deaths)
	metric("summit_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_lock() -> void:
	await _begin()
	await _respawn_at(4)
	var started := Engine.get_physics_frames()
	var done := await _play_lock()
	check(done and await _play_lock_exit(), "SP5 the lock is played through %s" % _where())
	check(deaths == 0, "no deaths in SP5 (%d)" % deaths)
	metric("lock_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func _place(cell: Vector2) -> void:
	player().teleport(cell * T + Vector2(0.0, -1.0))
	player().velocity = Vector2.ZERO
	player().reset_physics_interpolation()
	await physics_frames(3)


func _spiders() -> Array:
	return level.find_children("*", "Spider", true, false)


func test_structure() -> void:
	await _begin()
	check(level.level_name == "Level 06", "level name (got '%s')" % level.level_name)
	check(level.next_level_path == "res://levels/level07/Level07.tscn", "Level 6 leads to %s" % level.next_level_path)
	var exit: Node = level.get_node_or_null("LevelDoneArea")
	check(exit != null and not exit.is_final_level, "its exit leads on")
	check(level.get_node("Checkpoints").get_child_count() == CHECKPOINT_CELLS.size(), "%d checkpoints" % CHECKPOINT_CELLS.size())
	for i in CHECKPOINT_CELLS.size():
		check(_checkpoints()[i].global_position.distance_to(CHECKPOINT_CELLS[i] * T) < 12.0, "checkpoint %d is where the route expects it" % (i + 1))
	check(ctl != null and ctl.get_parent() == level, "the phase controller is a direct child of the level")
	var threads := [[Vector2(19, -54), "yoyo"], [Vector2(27, -56), "yoyo"], [Vector2(35, -58), "yoyo"], [Vector2(19, -78), "abseil"], [Vector2(10, -213), "swing"]]
	check(_spiders().size() == threads.size(), "%d spiders (got %d)" % [threads.size(), _spiders().size()])
	for entry: Array in threads:
		var spider := _spider_near(entry[0])
		check(spider.mode_name() == entry[1], "the spider at %s works a %s thread (got %s)" % [entry[0], entry[1], spider.mode_name()])
		check(spider.lethal == (entry[1] == "swing"), "only the summit spider kills (%s)" % entry[0])
	var hook_points := level.find_children("*", "HookPoint", true, false)
	check(hook_points.size() == 1 and not hook_points[0].is_fragile(), "one hook point, and it never breaks")
	var winds := level.get_children().filter(func(node: Node) -> bool: return node is WindZone)
	check(winds.size() == 8, "8 wind zones (got %d)" % winds.size())
	check(get_tree().get_nodes_in_group(Rope.GROUP).size() == 2, "two ropes")
	await _finish()


func test_launcher_opens_level_6_without_recording_times() -> void:
	var launcher: Node = load(LAUNCHER).instantiate()
	get_tree().root.add_child(launcher)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == LEVEL, "the launcher opens Level 6 (got %s)" % get_tree().current_scene.scene_file_path)
	check(LeaderboardManager.was_skipped(), "a run started from the launcher records no times")
	await physics_frames(30)
	launcher.queue_free()
	LeaderboardManager.clear_skip_detection()


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await _begin()
	for i in range(1, CHECKPOINT_CELLS.size() + 1):
		await _respawn_at(i)
		var group := ctl.group
		await physics_frames(90)
		var spot: Vector2 = CHECKPOINT_CELLS[i - 1]
		check(not player().is_dead and player().is_on_floor(), "checkpoint %d: standing after the respawn %s" % [i, _where()])
		check(absf(_cell().x - spot.x) < 1.5 and absf(_cell().y - spot.y) < 0.6, "checkpoint %d: respawned on its flag %s" % [i, _where()])
		check(ctl.group == group and ctl.group == ctl._checkpoint_group, "checkpoint %d: the colours it saw come back" % i)
	await _finish()


func test_spiders_and_wind_restart_the_same_after_a_death() -> void:
	await _begin()
	var zones := level.get_children().filter(func(node: Node) -> bool: return node is WindZone)
	var first := _sample_world(zones)
	await physics_frames(200)
	await _respawn_at(6)
	var died_at := Engine.get_physics_frames()
	player().die()
	await _wait_alive()
	for zone: WindZone in zones:
		check(zone._base >= died_at and zone._base <= died_at + 2, "the wind cycle restarts on the death frame (%d, died at %d)" % [zone._base, died_at])
	var again := _sample_world(zones)
	for key: String in first:
		if key.begins_with("wind "):
			check(first[key] == again[key], "%s blows the same after a death" % key)
	var spider_lag: int = again["spider_born"] - again["wind_base"]
	metric("spider_lag_behind_wind_after_death_ticks", spider_lag)
	metric("spider_lag_behind_wind_at_load_ticks", first["spider_born"] - first["wind_base"])
	check(spider_lag < 30, "spiders come back within half a second of the wind restart (%d ticks)" % spider_lag)
	check(_spiders().size() == 5, "all five spiders are back")
	for spider: Spider in _spiders():
		var before: Dictionary = first["spiders"].get(spider.home, {})
		check(not before.is_empty() and spider.mode_name() == before["mode"], "the spider at %s keeps its %s thread" % [spider.home / T, before.get("mode", "?")])
		check(again["spiders"][spider.home]["tick"] < 60, "the spider at %s starts its rhythm afresh" % [spider.home / T])
	await _finish()


func _sample_world(zones: Array) -> Dictionary:
	var sample := {"spiders": {}}
	sample["wind_base"] = zones[0]._base
	var youngest := 1 << 30
	for spider: Spider in _spiders():
		sample["spiders"][spider.home] = {"mode": spider.mode_name(), "tick": spider._tick}
		youngest = mini(youngest, spider._tick)
	sample["spider_born"] = Engine.get_physics_frames() - youngest
	for zone: WindZone in zones:
		var envelope := PackedFloat32Array()
		for k in range(0, 600, 5):
			envelope.append(snappedf(zone._signed_envelope(zone._base + k), 0.001))
		sample["wind %s" % (zone.global_position / T)] = envelope
	return sample


func _fall_into_the_valve(hole: Vector2) -> void:
	await _place(Vector2(hole.x, hole.y - 0.6))
	check(await _until(func() -> bool: return player().velocity.y < -500.0, 120), "valve at %.0f: falling into the hole throws you back up" % hole.y)
	await _until(func() -> bool: return player().velocity.y > 0.0, 120)
	check(await _glide(hole.x - 3.0, hole.y, 2.0, 52.0, 200), "valve at %.0f: back on the deck %s" % [hole.y, _where()])


func test_no_soft_locks_at_the_risky_places() -> void:
	await _begin()
	await _respawn_at(2)
	await _place(Vector2(17.0, -37))
	_hold(-1)
	check(await _until(func() -> bool: return not player().is_on_floor(), 120), "silk gate: off the catch shelf to the left %s" % _where())
	check(await _until(func() -> bool: return player().is_on_floor(), 120) and absf(_cell().y + 31.0) < 0.5, "silk gate: a shove onto the catch shelf only costs height, down to the spring shelf %s" % _where())
	_hold(0)
	await _stand_at(6.0)
	check(await _spring_to_the_cyan_ledge(), "silk gate: and the spring leads straight back up %s" % _where())

	await _respawn_at(3)
	await _fall_into_the_valve(Vector2(46.5, -64))

	await _respawn_at(4)
	ctl.set_state(1)
	await _place(Vector2(44.5, -94))
	var rope := _rope_near(Vector2(39, -103))
	var before := swaps
	press("move_up")
	_hold(-1)
	check(await _grab(rope), "lock: a jump into the rope catches it %s" % _where())
	check(swaps == before + 1 and ctl.group == 0, "lock: that jump turns amber solid, so the last cyan ledge is gone")
	press("jump_off_rope")
	await physics_frames(2)
	release("jump_off_rope")
	_hold(0)
	check(await _until(func() -> bool: return player().is_on_floor(), 300) and _cell().y > -95.0 and not player().is_dead, "lock: off the rope you land back in the lock %s" % _where())

	await _respawn_at(5)
	await _fall_into_the_valve(Vector2(23.5, -118))
	var kite := _rope_near(Vector2(34, -166))
	await _place(Vector2(17.0, -153))
	await _until(func() -> bool: return _rope_tip(kite).x < 19.0, 600)
	press("move_up")
	await _grab(kite)
	await physics_frames(30)
	press("jump_off_rope")
	await physics_frames(2)
	release("jump_off_rope")
	check(await _until(func() -> bool: return player().is_on_floor(), 400) and not player().is_dead, "kite: a fall off the rope lands alive %s" % _where())
	check(_cell().y >= -153.5 and _cell().y <= -117.5, "kite: the fall ends in the thermal or on the storm deck, which lead back up %s" % _where())

	await _respawn_at(6)
	await _fall_into_the_valve(Vector2(49.5, -182))
	ctl.set_state(1)
	await _place(Vector2(30.5, -191))
	check(player().is_on_floor(), "two lids: standing on the cyan lid %s" % _where())
	press("move_up")
	_hold(-1)
	await _until(func() -> bool: return _cell().y < -192.0 and player().is_on_wall_only(), 120)
	release("move_left")
	press("move_right")
	await physics_frames(3)
	_hold(0)
	await _until(func() -> bool: return player().velocity.y > -150.0, 120)
	release("move_up")
	check(await _glide(20.0, -201, 14.0, 29.4), "two lids: from the cyan lid a jump and a wall jump still get out %s" % _where())

	await release_inputs()
	await _wait_alive()
	ctl.set_state(1)
	await _place(Vector2(31.5, -191))
	press("move_up")
	await physics_frames(10)
	release("move_up")
	check(await _until_dead(400), "two lids: without the wall jump the amber lid sends you down onto the spikes")
	await _wait_alive()

	await _respawn_at(7)
	await _place(Vector2(15.0, -201))
	_hold(-1)
	check(await _until_dead(300), "summit: off the shelf into the pit kills")
	await _wait_alive()
	await _finish()


## The claims the set pieces rest on: the thermal needs the gust, and the last swing only reaches the summit in a lull.
func test_the_wind_is_needed() -> void:
	await _begin()
	await _respawn_at(5)
	var zone := _wind_near(Vector2(12, -135))
	await _place(Vector2(14.6, -125))
	if ctl.group != 1:
		ctl.set_state(1)
	await physics_frames(3)
	check(await _until(func() -> bool: return zone._signed_envelope(Engine.get_physics_frames()) == 0.0 and zone._signed_envelope(Engine.get_physics_frames() + 60) == 0.0, 400), "thermal: a lull comes")
	press("move_up")
	_hold(-1)
	await _until(func() -> bool: return player().velocity.y > 0.0, 120)
	release("move_up")
	check(await _until(func() -> bool: return player().is_on_floor(), 300) and absf(_cell().y + 118.0) < 0.5, "thermal: a jump in the lull falls back to the deck %s" % _where())

	await _respawn_at(7)
	var gust := _wind_near(Vector2(37, -223))
	var reach := {}
	for blowing in [true, false]:
		await _wait_alive()
		deaths = 0
		await _place(Vector2(27.0, -209))
		var wanted := func() -> bool:
			var now := Engine.get_physics_frames()
			if blowing:
				return gust._signed_envelope(now) > 0.99 and gust._signed_envelope(now + 40) > 0.5
			return gust._signed_envelope(now) < 0.01 and gust._signed_envelope(now + 90) < 0.01
		check(await _until(wanted, 400), "summit: %s" % ("a gust" if blowing else "a lull"))
		var furthest := await _swing_from_the_roof(150)
		reach[blowing] = furthest
		metric("summit_swing_reach_%s" % ("gust" if blowing else "lull"), snappedf(furthest, 0.1))
		player().die()
	await _wait_alive()
	check(reach[true] + 0.44 < 46.0, "summit: hooked in a gust, the swing never carries over the summit ledge (furthest %.1f)" % reach[true])
	check(reach[false] - 0.44 > 46.0, "summit: hooked in a lull, the swing carries right over it (furthest %.1f)" % reach[false])
	await _finish()


## Hooks the summit point from the roof and returns the furthest x the swing reaches above the summit floor.
func _swing_from_the_roof(frames: int) -> float:
	var hook_point: HookPoint = level.find_children("*", "HookPoint", true, false)[0]
	var hook := player().get_node("GrapplingHook")
	press("grapple")
	await physics_frames(2)
	hook.cleanup_current_hook()
	hook.create_hook(hook.global_position, hook_point.global_position + Vector2(16.0, 4.0))
	var furthest := -INF
	for i in frames:
		await physics_frames(1)
		if _cell().y < -223.5:
			furthest = maxf(furthest, _cell().x)
	release("grapple")
	return furthest


func test_frame_cost_of_the_busiest_screen() -> void:
	await _begin()
	var screens := [[Vector2(21.0, -73), "weathervane"], [Vector2(30.0, -50), "silk_gate"], [Vector2(18.0, -153), "kite"], [Vector2(24.0, -201), "summit"]]
	var worst := 0.0
	var worst_name := ""
	for screen: Array in screens:
		await _place(screen[0])
		await physics_frames(30)
		var start := Time.get_ticks_usec()
		await physics_frames(240)
		var per_tick := float(Time.get_ticks_usec() - start) / 240.0 / 1000.0
		metric("%s_ms_per_tick" % screen[1], snappedf(per_tick, 0.01))
		if per_tick > worst:
			worst = per_tick
			worst_name = screen[1]
	metric("busiest_screen_ms_per_tick", snappedf(worst, 0.01))
	check(worst < 8.0, "the busiest screen (%s) stays under 8 ms a tick (%.2f)" % [worst_name, worst])
	await _finish()


## Tick windows of the tightest moves: the kite grab, the wall jump between the lids, and the hook in the lull.
func test_margins_of_the_hardest_moves() -> void:
	await _begin()
	_arm_the_exit()
	await _respawn_at(5)
	await _place(Vector2(17.0, -153))
	var kite := _rope_near(Vector2(34, -166))
	var gust_ticks := 0
	var kite_zone := _wind_near(Vector2(32, -159))
	for i in kite_zone._cycle_ticks * 3:
		await physics_frames(1)
		var tip := _rope_tip(kite)
		if tip.x < 19.5 and tip.y < -155.0:
			gust_ticks += 1
	gust_ticks = roundi(gust_ticks / 3.0)
	metric("kite_tip_over_the_ledge_ticks_per_cycle", gust_ticks)
	check(gust_ticks >= 20, "kite: the rope hangs over the ledge for at least a third of a second a cycle (%d ticks)" % gust_ticks)

	await _respawn_at(6)
	await _stand_at(39.0)
	await _set_colour(1)
	await _stand_at(41.0)
	await _run_to(36.8, -1, 120)
	press("move_up")
	var window := 0
	for i in 150:
		await physics_frames(1)
		_hold(-1 if _cell().x > 31.0 else 0)
		if _cell().y < -191.0 and _cell().y > -195.9 and player().velocity.y < 0.0:
			window += 1
		if player().velocity.y >= 0.0 and _cell().y < -190.0:
			break
	await release_inputs()
	metric("two_lids_wall_jump_window_ticks", window)
	check(window >= 12, "two lids: the wall jump has at least 12 ticks between the lids (%d)" % window)
	player().die()
	await _wait_alive()

	await _respawn_at(7)
	var gust := _wind_near(Vector2(37, -223))
	var latest := -1
	for delay in [0, 15, 30, 45, 60]:
		await _wait_alive()
		deaths = 0
		await _place(Vector2(27.0, -209))
		await _until(_lull_starts.bind(gust), 400)
		await physics_frames(delay)
		var landed := await _hook_and_land()
		if landed:
			latest = delay
		player().die()
	await _wait_alive()
	metric("summit_hook_latest_delay_into_the_lull_ticks", latest)
	check(latest >= 15, "summit: the hook still works a quarter second into the lull (latest %d ticks)" % latest)
	await _finish()


func _lull_starts(zone: WindZone) -> bool:
	var now := Engine.get_physics_frames()
	return zone._signed_envelope(now) < 0.05 and zone._signed_envelope(now - 2) >= 0.05


func _hook_and_land() -> bool:
	var hook_point: HookPoint = level.find_children("*", "HookPoint", true, false)[0]
	var hook := player().get_node("GrapplingHook")
	press("grapple")
	await physics_frames(2)
	hook.cleanup_current_hook()
	hook.create_hook(hook.global_position, hook_point.global_position + Vector2(16.0, 4.0))
	var over := await _until(func() -> bool: return _cell().x > 46.4 and _cell().y < -223.5, 240)
	release("grapple")
	if not over:
		return false
	return await _glide(48.0, -223, 46.0, 52.0)
