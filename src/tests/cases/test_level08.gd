extends "res://tests/hook_toy_test.gd"
## Level 8 "Hoist": each set piece played from its checkpoint with the real input actions and real hook shots, then the whole run.

const LEVEL := "res://levels/level08/Level08.tscn"
const LAUNCHER := "res://levels/level08/level08_launcher.tscn"
const T := 16.0
const FEET := 3.0
const AIR_ACCEL := 300.0
const SCREEN := Vector2(827.0, 480.0)
const START_TICKS := 240
const CRANE_CRATE := Vector2(125, 52)
const CRANE_SHELF := 53.0
const CRANE_SHOT_DELAY := 4
const LIFT_SAW_FRAC := 0.0
const THROW_FRAC := 0.7
const BREAKOUT_TICKS := 45
const BREAKOUT_SHOT_VY := -400.0
const SURFACE := -33.0
const RELAY_SAW_LEAD := 30.0
const LAST_LINE_TICKS := 45
const EXIT_CELL := Vector2(360.5, -57)
const SPREAD_RUNS := 6
const COST_TICKS := 240
const CHECKPOINT_CELLS := [Vector2(40.5, 60), Vector2(76.5, 57), Vector2(131.5, 47), Vector2(152.5, 30), Vector2(203.5, 30), Vector2(217.5, 16), Vector2(231.5, -33), Vector2(313.5, -37)]

var deaths := 0
var loaded_at := 0
var trace := false
var off_screen_shots := 0
var probing := false


func _count_death() -> void:
	deaths += 1


func _begin() -> void:
	await use_level(LEVEL)
	loaded_at = Engine.get_physics_frames()
	deaths = 0
	off_screen_shots = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await _graphs_ready()


func _finish() -> void:
	await release_inputs()
	check(off_screen_shots == 0, "%d hook shots aimed at targets off the screen" % off_screen_shots)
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


## A check that stays quiet while a sweep probes timings that are meant to fail.
func _ok(condition: bool, message: String) -> bool:
	return condition if probing else check(condition, message)


## How many neighbours of `index` in a row, itself included, came out true.
func _band(results: Array, index: int) -> int:
	if not results[index]:
		return 0
	var low := index
	var high := index
	while low > 0 and results[low - 1]:
		low -= 1
	while high < results.size() - 1 and results[high + 1]:
		high += 1
	return high - low + 1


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
	check(level._current_checkpoint == checkpoint.get_path(), "checkpoint %d is taken" % index)
	player().die()
	await _wait_alive()
	await _graphs_ready()
	deaths = 0


func _die_and_return() -> void:
	player().die()
	await _wait_alive()
	await _until(func() -> bool: return not GameManager._input_disabled, 300)
	await _graphs_ready()
	deaths = 0


func _wait_alive() -> void:
	for i in 600:
		await get_tree().physics_frame
		if not player().is_dead and not level._is_recreating_nodes:
			break
	await physics_frames(2)


func _cell() -> Vector2:
	return Vector2(player().global_position.x / T, (player().global_position.y + FEET) / T)


func _where() -> String:
	return "(%.1f, %.1f)" % [_cell().x, _cell().y]


func _trace() -> void:
	if not trace or Engine.get_physics_frames() % 4 != 0:
		return
	print("TRACE f%d p%s v%s %s hooked %s" % [Engine.get_physics_frames(), _where(), player().velocity.round(),
			player().fsm.current_state.state_name, hook.is_hooked()])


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


## Steps until `done` returns true; false on death or timeout.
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


func _stop(frames := 1) -> void:
	_hold(0)
	await physics_frames(frames)


## Runs to cell_x and stops there with no speed left.
func _stand_at(cell_x: float, max_frames := 600) -> bool:
	for attempt in 6:
		if absf(_cell().x - cell_x) < 0.15 and player().is_on_floor() and absf(player().velocity.x) < 1.0:
			return true
		var direction := 1 if cell_x > _cell().x else -1
		var friction := player().movement_data.friction
		var arrived := func() -> bool:
			var vx := player().velocity.x
			var brake := vx * absf(vx) / (2.0 * friction) / T
			return (_cell().x + brake - cell_x) * direction >= -0.05
		_hold(direction)
		if not await _until(arrived, max_frames):
			return false
		await _stop()
		await _until(func() -> bool: return player().is_on_floor() and absf(player().velocity.x) < 1.0, 60)
	return absf(_cell().x - cell_x) < 0.3


func _landed_on(row: float, min_x := -INF, max_x := INF) -> bool:
	return player().is_on_floor() and absf(_cell().y - row) < 0.25 and _cell().x >= min_x and _cell().x <= max_x \
			and not player()._is_in_knockback


func _until_landed(row: float, min_x := -INF, max_x := INF, max_frames := 400) -> bool:
	return await _until(func() -> bool: return _landed_on(row, min_x, max_x), max_frames)


## From on top of a crate: steps back to its near edge, runs across it and jumps off its far edge toward target_x.
func _climb_off(crate: HookCrate, direction: int, target_x: float) -> bool:
	var near_edge := (crate.global_position.x - direction * (HookCrate.HALF - 4.0)) / T
	var far_edge := (crate.global_position.x + direction * (HookCrate.HALF - 6.0)) / T
	if not await _stand_at(near_edge):
		return false
	_hold(direction)
	if not await _until(func() -> bool: return (_cell().x - far_edge) * direction >= 0.0, 60):
		return false
	return await _hop_to(target_x)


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


## Steers in the air toward target_x until the player stands again, then checks the landing.
func _steer_to(target_x: float, row: float, min_x: float, max_x: float, max_frames := 150) -> bool:
	for i in max_frames:
		var dx := (target_x - _cell().x) * T
		var vx := player().velocity.x
		var braking := vx * absf(vx) / (2.0 * AIR_ACCEL)
		_hold(1 if dx - braking > 2.0 else (-1 if dx - braking < -2.0 else 0))
		await physics_frames(1)
		_trace()
		if deaths > 0:
			break
		if i > 3 and player().is_on_floor():
			break
	_hold(0)
	return _landed_on(row, min_x, max_x)


func _screen_rect() -> Rect2:
	var camera: Camera2D = player().get_node("Camera2D")
	return Rect2(camera.get_screen_center_position() - SCREEN / 2.0, SCREEN)


## A shot fired on the next tick toward `target`; counts it when the target is not on the screen.
func _shoot(target: Vector2) -> void:
	if not _screen_rect().has_point(target):
		off_screen_shots += 1
		print("OFF SCREEN shot at %s, screen %s" % [target / T, _screen_rect()])
	await between_ticks()
	shoot_at(target)


func _hooked_within(ticks: int) -> bool:
	for i in ticks:
		await get_tree().physics_frame
		_trace()
		if hook.is_hooked():
			return true
		if deaths > 0:
			return false
	return hook.is_hooked()


func _let_go() -> void:
	release("grapple")
	await physics_frames(1)


## Lets go of a crate reeled in from the ground and waits until the player stands again.
func _drop_the_crate() -> void:
	release("grapple")
	await physics_frames(5)


func _rails() -> Array:
	return level.get_node("HookPoints").get_children().filter(func(n: Node) -> bool: return n is RailHook)


func _rail_near(cell: Vector2) -> RailHook:
	var best: RailHook = null
	for rail: RailHook in _rails():
		if best == null or rail.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T):
			best = rail
	return best


func _crate_near(cell: Vector2) -> HookCrate:
	var best: HookCrate = null
	for crate: HookCrate in level.get_node("Crates").get_children():
		if best == null or crate.home.distance_to(cell * T) < best.home.distance_to(cell * T):
			best = crate
	return best


## Waits until the carriage is near `end` (0 the first corner, 1 the last), then shoots where the strap is now.
func _catch_at_end(rail: RailHook, end: int, within := 20.0, max_frames := 900) -> bool:
	var target_distance := 0.0 if end == 0 else rail.route_length()
	var near := func() -> bool: return absf(rail._distance - target_distance) < within
	if not await _until(near, max_frames):
		return _ok(false, "the carriage at %s never came near its %s end" % [(rail.global_position / T).round(), "first" if end == 0 else "last"])
	await _shoot(strap_bite(rail))
	return await _hooked_within(45)


func _ride_until(done: Callable, max_frames := 900) -> bool:
	return await _until(func() -> bool: return done.call() or not hook.is_hooked(), max_frames) and hook.is_hooked()


func _at_rail_end(rail: RailHook, end: int, within := 2.0) -> bool:
	return absf(rail._distance - (0.0 if end == 0 else rail.route_length())) < within


# ------------------------------------------------------------------------------------------- Act I

## SP1: walk to the pit edge, catch the carriage at its left end, ride it over the pit and let go above the far ledge.
func _play_first_car() -> bool:
	var rail := _rail_near(Vector2(12, 54))
	if not await _stand_at(12.0):
		return _ok(false, "first car: stand at the pit edge %s" % _where())
	if not _ok(await _catch_at_end(rail, 0), "first car: catch the carriage %s" % _where()):
		return false
	if not _ok(await _ride_until(func() -> bool: return _at_rail_end(rail, 1, 6.0)), "first car: ride to the far end %s" % _where()):
		return false
	await _let_go()
	if not await _until_landed(60, 32.0, 44.0, 120):
		return _ok(false, "first car: land on the far ledge %s" % _where())
	return await _stand_at(40.5)


## SP2: ride the first carriage to its right end and swap to the second strap where their ends meet.
func _play_changeover() -> bool:
	var first := _rail_near(Vector2(42, 54))
	var second := _rail_near(Vector2(61, 50))
	if not await _stand_at(42.6):
		return _ok(false, "changeover: stand under the first carriage %s" % _where())
	if not _ok(await _catch_at_end(first, 0), "changeover: catch the first carriage %s" % _where()):
		return false
	if not _ok(await _ride_until(func() -> bool: return _at_rail_end(first, 1, 10.0) and _at_rail_end(second, 0, 24.0)),
			"changeover: ride to where the ends meet %s" % _where()):
		return false
	await _let_go()
	await _shoot(strap_bite(second))
	if not _ok(await _hooked_within(30), "changeover: catch the second strap %s" % _where()):
		return false
	if not _ok(await _ride_until(func() -> bool: return _at_rail_end(second, 1, 6.0)), "changeover: ride the second carriage %s" % _where()):
		return false
	await _let_go()
	if not await _until_landed(57, 71.0, 80.0, 120):
		return _ok(false, "changeover: land on the crane floor %s" % _where())
	return await _stand_at(74.5)


## SP3 part 1: pull the crate to the foot of the wall, climb it and jump onto the wall.
func _play_crane_step() -> bool:
	var crate := _crate_near(Vector2(72, 56))
	if not await _stand_at(96.4):
		return _ok(false, "crane: reach the foot of the wall %s" % _where())
	await _shoot(crate.global_position)
	if not _ok(await _hooked_within(45) and hook.is_pulling(), "crane: reel the first crate in from the ground %s" % _where()):
		return false
	var resting := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.x > 90.0 * T
	if not _ok(await _until(resting, 300), "crane: the crate comes to rest by the wall (%s)" % (crate.global_position / T)):
		return false
	await _drop_the_crate()
	if not await _hop_to(crate.global_position.x / T) or not _landed_on(55, crate.global_position.x / T - 1.2, crate.global_position.x / T + 1.2):
		return _ok(false, "crane: hop onto the crate %s" % _where())
	if not await _climb_off(crate, 1, 99.0) or not _landed_on(51, 97.0, 106.0):
		return _ok(false, "crane: jump onto the wall %s" % _where())
	return true


## SP3 part 2: jump at the spike pit and hook the shelf crate from the air, land on the shelf, then pull the crate to the exit wall and climb.
func _play_crane_swing(shot_delay := CRANE_SHOT_DELAY) -> bool:
	var crate := _crate_near(CRANE_CRATE)
	if not await _stand_at(100.0):
		return false
	_hold(1)
	if not await _until(func() -> bool: return _cell().x >= 105.6, 120):
		return _ok(false, "crane: run at the pit %s" % _where())
	await _jump()
	for i in shot_delay:
		await physics_frames(1)
		_release_jump_after_the_peak()
	await _shoot(crate.global_position + Vector2(-HookCrate.HALF, 0))
	if not _ok(await _hooked_within(45) and not hook.is_pulling(), "crane: the crate holds the hook from the air %s" % _where()):
		return false
	var above_shelf := func() -> bool: return _cell().x > 120.4 and _cell().y < CRANE_SHELF - 0.5
	if not _ok(await _until(above_shelf, 120), "crane: swing up over the shelf %s" % _where()):
		return false
	await _let_go()
	_hold(0)
	if not await _until(func() -> bool: return player().is_on_floor(), 120) or _cell().y > CRANE_SHELF + 0.3:
		return _ok(false, "crane: land on the shelf or the crate %s" % _where())
	for i in 3:
		if player().global_position.x > crate.global_position.x + HookCrate.HALF:
			break
		if not await _hop_to(crate.global_position.x / T + 2.2):
			return _ok(false, "crane: hop past the crate on the shelf %s" % _where())
	if not _ok(_landed_on(CRANE_SHELF, crate.global_position.x / T + 1.0, 129.0), "crane: stand right of the crate %s" % _where()):
		return false
	if not await _stand_at(128.4):
		return _ok(false, "crane: reach the foot of the exit wall %s" % _where())
	await _shoot(crate.global_position)
	if not _ok(await _hooked_within(45) and hook.is_pulling(), "crane: reel the shelf crate in %s" % _where()):
		return false
	var resting := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.x > 125.0 * T
	if not _ok(await _until(resting, 300), "crane: the shelf crate comes to rest by the exit wall (%s)" % (crate.global_position / T)):
		return false
	await _drop_the_crate()
	if not await _hop_to(crate.global_position.x / T) or not _landed_on(CRANE_SHELF - 2, crate.global_position.x / T - 1.2, crate.global_position.x / T + 1.2):
		return _ok(false, "crane: hop onto the shelf crate %s" % _where())
	if not await _climb_off(crate, 1, 131.0) or not _landed_on(CRANE_SHELF - 6, 129.0, 140.0):
		return _ok(false, "crane: jump up the exit wall %s" % _where())
	return true


# ------------------------------------------------------------------------------------------- Act II

func _traps() -> Array:
	return level.get_node("Traps").get_children()


func _saw_near(cell: Vector2) -> RailSaw:
	var best: RailSaw = null
	for trap in _traps():
		if trap is RailSaw and (best == null or trap.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = trap
	return best


func _saw_frac(saw: RailSaw, ahead := 0) -> float:
	return fposmod(saw.phase + saw.speed * (saw._tick + ahead) / float(Engine.physics_ticks_per_second) / saw.cycle_length(), 1.0)


func _plate() -> SwitchPlate:
	return level.get_node("Switches").get_children().filter(func(n: Node) -> bool: return n is SwitchPlate)[0]


## SP4: stand under the waiting lift, hook it when the saw has just passed its column, ride up and step off in the tunnel.
func _play_lift(saw_frac := LIFT_SAW_FRAC) -> bool:
	var lift := _rail_near(Vector2(143, 42))
	var saw := _saw_near(Vector2(139, 34))
	if not await _stand_at(143.5):
		return _ok(false, "lift: stand under the lift %s" % _where())
	if not await _until(func() -> bool: return absf(_saw_frac(saw) - saw_frac) < 0.01, 600):
		return _ok(false, "lift: wait for the saw")
	await _shoot(strap_bite(lift))
	if not _ok(await _hooked_within(30), "lift: hook the waiting carriage %s" % _where()):
		return false
	if not _ok(await _ride_until(func() -> bool: return _at_rail_end(lift, 1, 1.0) and lift._ride_speed == 0.0, 600), "lift: ride to the top past the saw %s" % _where()):
		return false
	await _let_go()
	if not await _until_landed(30, 150.0, 157.0, 120):
		return _ok(false, "lift: land in the tunnel %s" % _where())
	return await _stand_at(152.5)


## SP5 part 1: stand beside the plate and reel the crate off its shelf onto it.
func _place_the_counterweight() -> bool:
	var crate := _crate_near(Vector2(158, 22))
	var plate := _plate()
	var rail := _rail_near(Vector2(174, 23))
	var spot := (plate.global_position.x + HookCrate.HALF + HookCrate.PLAYER_HALF + crate.stop_gap) / T
	if not await _stand_at(spot):
		return _ok(false, "counterweight: stand beside the plate %s" % _where())
	await _shoot(crate.global_position)
	if not _ok(await _hooked_within(45) and hook.is_pulling(), "counterweight: reel the crate in from the ground %s" % _where()):
		return false
	var resting := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.y > 28.0 * T
	if not _ok(await _until(resting, 300), "counterweight: the crate comes to rest (%s)" % (crate.global_position / T)):
		return false
	await _drop_the_crate()
	return _ok(plate.is_on() and rail.active, "counterweight: the crate holds the plate down and the rail runs (crate %.2f, plate %.2f)" % [crate.global_position.x / T, plate.global_position.x / T])


## SP5: place the counterweight, then ride the rail it starts over the spikes.
func _play_counterweight() -> bool:
	var rail := _rail_near(Vector2(174, 23))
	if not await _place_the_counterweight():
		return false
	if not await _stand_at(174.5):
		return _ok(false, "counterweight: stand under the rail %s" % _where())
	if not _ok(await _catch_at_end(rail, 0), "counterweight: catch the carriage %s" % _where()):
		return false
	if not _ok(await _ride_until(func() -> bool: return _at_rail_end(rail, 1, 6.0)), "counterweight: ride over the spikes %s" % _where()):
		return false
	await _let_go()
	if not await _until_landed(30, 200.0, 215.0, 120):
		return _ok(false, "counterweight: land on the far ledge %s" % _where())
	return await _stand_at(203.5)


# ------------------------------------------------------------------------------------------- Act III

func _hook_points() -> Array:
	return level.get_node("HookPoints").get_children().filter(func(n: Node) -> bool: return n is HookPoint)


func _point_near(cell: Vector2) -> HookPoint:
	var best: HookPoint = null
	for point: HookPoint in _hook_points():
		if best == null or point.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T):
			best = point
	return best


func _bite(point: HookPoint) -> Vector2:
	return point.get_node("CollisionShape2D").global_position + Vector2(0, 2.5)


## Catches a catapult at its foot, rides the up-stroke and lets go once the carriage is `frac` of the way up, steering `direction`.
func _throw(rail: RailHook, frac: float, direction: int, piece: String) -> bool:
	if not _ok(await _catch_at_end(rail, 0), "%s: catch the catapult %s" % [piece, _where()]):
		return false
	var rising := func() -> bool: return rail._distance >= frac * rail.route_length() and rail.distance_at(rail._tick + 1) > rail._distance
	if not _ok(await _ride_until(rising, 240), "%s: ride the up-stroke %s" % [piece, _where()]):
		return false
	await _let_go()
	_hold(direction)
	return true


## SP6: stand under the foot of the slanted catapult, ride it up and let go near the top onto the ledge.
func _play_first_throw(frac := THROW_FRAC) -> bool:
	var rail := _rail_near(Vector2(208, 25))
	if not await _stand_at(208.5):
		return _ok(false, "first throw: stand under the catapult %s" % _where())
	if not await _throw(rail, frac, 1, "first throw"):
		return false
	if not _ok(await _steer_to(218.0, 16, 214.0, 228.0), "first throw: land on the ledge %s" % _where()):
		return false
	return true


## SP7: throw onto the floating girder and steer to stay on it, then throw onto the top ledge.
func _play_stack(frac := THROW_FRAC) -> bool:
	var second := _rail_near(Vector2(220, 11))
	var third := _rail_near(Vector2(207, -3))
	if not await _stand_at(220.5):
		return _ok(false, "stack: stand under the second catapult %s" % _where())
	if not await _throw(second, frac, -1, "stack"):
		return false
	if not _ok(await _steer_to(207.5, 2, 205.0, 212.0), "stack: land on the girder %s" % _where()):
		return false
	if not await _stand_at(207.5):
		return _ok(false, "stack: stand under the third catapult %s" % _where())
	if not await _throw(third, frac, 1, "stack"):
		return false
	if not _ok(await _steer_to(220.0, -12, 213.0, 228.0), "stack: land on the top ledge %s" % _where()):
		return false
	return true


## SP8: throw straight up through the mouth, hook the point in the sky near the top of the throw and swing out onto the surface.
func _play_breakout(ticks := BREAKOUT_TICKS, shot_vy := BREAKOUT_SHOT_VY, frac := THROW_FRAC) -> bool:
	var rail := _rail_near(Vector2(216, -17))
	var point := _point_near(Vector2(229, -38))
	if not await _stand_at(216.5):
		return _ok(false, "breakout: stand under the last catapult %s" % _where())
	if not await _throw(rail, frac, 0, "breakout"):
		return false
	if not _ok(await _until(func() -> bool: return player().velocity.y > shot_vy, 60), "breakout: fly up toward the top of the throw %s" % _where()):
		return false
	await _shoot(_bite(point))
	if not _ok(await _hooked_within(30), "breakout: hook the point over the cliff %s" % _where()):
		return false
	_hold(1)
	for i in ticks:
		await physics_frames(1)
		_trace()
	var released_at := _cell()
	await _let_go()
	if not _ok(await _steer_to(231.5, SURFACE, 228.5, 245.0), "breakout: land on the surface %s, let go at %s" % [_where(), released_at]):
		return false
	return true


# ------------------------------------------------------------------------------------------- Act IV

func _saw_rising_near_top(saw: RailSaw, within: float) -> bool:
	return saw.distance_at(saw._tick) < within and saw.distance_at(saw._tick + 1) < saw.distance_at(saw._tick)


## SP9: ride each waiting carriage to its end, then cross to the next strap once the saw in the gap has risen out of the way.
func _play_relay(lead := RELAY_SAW_LEAD) -> bool:
	var rails := [_rail_near(Vector2(259, -42)), _rail_near(Vector2(278, -42)), _rail_near(Vector2(297, -42))]
	var saws := [_saw_near(Vector2(275, -47)), _saw_near(Vector2(294, -47))]
	if not await _stand_at(259.5):
		return _ok(false, "relay: stand under the first carriage %s" % _where())
	await _shoot(strap_bite(rails[0]))
	if not _ok(await _hooked_within(30), "relay: hook the first carriage %s" % _where()):
		return false
	for i in rails.size():
		var rail: RailHook = rails[i]
		if not _ok(await _ride_until(func() -> bool: return _at_rail_end(rail, 1, 0.5), 300), "relay: ride carriage %d to its end %s" % [i + 1, _where()]):
			return false
		if i == rails.size() - 1:
			break
		var saw: RailSaw = saws[i]
		if not _ok(await _until(func() -> bool: return _saw_rising_near_top(saw, lead), 400), "relay: wait for saw %d" % (i + 1)):
			return false
		await _let_go()
		await _shoot(strap_bite(rails[i + 1]))
		if not _ok(await _hooked_within(30), "relay: catch carriage %d across the gap %s" % [i + 2, _where()]):
			return false
	await _let_go()
	if not _ok(await _steer_to(316.0, -37, 311.0, 325.0), "relay: drop onto the island %s" % _where()):
		return false
	return true


## SP10: throw off the island, hook the one-shot point at the top of the throw and swing onto the exit platform.
## Holds the one-shot rope for `ticks`, or with 0 until the feet are over the exit deck as a player would.
func _play_last_line(ticks := 0, shot_vy := BREAKOUT_SHOT_VY, frac := THROW_FRAC) -> bool:
	var rail := _rail_near(Vector2(322, -42))
	var point := _point_near(Vector2(348, -62))
	if not await _stand_at(322.5):
		return _ok(false, "last line: stand under the last catapult %s" % _where())
	if not await _throw(rail, frac, 1, "last line"):
		return false
	if not _ok(await _until(func() -> bool: return player().velocity.y > shot_vy, 60), "last line: fly up %s" % _where()):
		return false
	await _shoot(_bite(point))
	if not _ok(await _hooked_within(30), "last line: hook the one-shot point %s" % _where()):
		return false
	_hold(1)
	var over_deck := func() -> bool: return _cell().x >= 349.0 and _cell().y <= -57.3
	for i in (ticks if ticks > 0 else 150):
		if ticks == 0 and over_deck.call():
			break
		await physics_frames(1)
		_trace()
	await _let_go()
	if not _ok(await _steer_to(352.0, -57, 347.0, 366.0), "last line: land on the exit platform %s" % _where()):
		return false
	return true


func _arm_the_exit() -> Array:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)
	var reached := [false]
	exit.body_entered.connect(func(body: Node2D) -> void: reached[0] = reached[0] or body == player())
	return reached


func _count(test: Callable) -> int:
	var found := 0
	var stack: Array[Node] = [level]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if test.call(node):
			found += 1
		stack.append_array(node.get_children())
	return found


func _sweep(play: Callable, values: Array, respawn: int, teleport := Vector2.INF) -> Array:
	var results := []
	for value: Variant in values:
		await _begin()
		await _respawn_at(respawn)
		if teleport != Vector2.INF:
			player().teleport(Vector2(teleport.x * T, teleport.y * T - FEET))
			await physics_frames(5)
		probing = true
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0 and off_screen_shots == 0)
		probing = false
		await release_inputs()
	return results


func test_first_car() -> void:
	await _begin()
	var started := Engine.get_physics_frames()
	check(await _play_first_car(), "the first car is played through %s" % _where())
	check(deaths == 0, "no deaths on the first car (%d)" % deaths)
	metric("first_car_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_changeover() -> void:
	await _begin()
	await _respawn_at(1)
	var started := Engine.get_physics_frames()
	check(await _play_changeover(), "the changeover is played through %s" % _where())
	check(deaths == 0, "no deaths on the changeover (%d)" % deaths)
	metric("changeover_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_crane() -> void:
	await _begin()
	await _respawn_at(2)
	var started := Engine.get_physics_frames()
	check(await _play_crane_step(), "the crane step is played through %s" % _where())
	check(await _play_crane_swing(), "the crane swing is played through %s" % _where())
	check(deaths == 0, "no deaths in the crane (%d)" % deaths)
	metric("crane_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_lift() -> void:
	await _begin()
	await _respawn_at(3)
	var started := Engine.get_physics_frames()
	check(await _play_lift(), "the lift is played through %s" % _where())
	check(deaths == 0, "no deaths on the lift (%d)" % deaths)
	metric("lift_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_counterweight() -> void:
	await _begin()
	await _respawn_at(4)
	var started := Engine.get_physics_frames()
	check(await _play_counterweight(), "the counterweight is played through %s" % _where())
	check(deaths == 0, "no deaths in the counterweight (%d)" % deaths)
	metric("counterweight_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


## SP4 margin: the moment of the hook-up against the saw's sweep, in steps of a twentieth of its cycle.
func test_margin_lift() -> void:
	await _begin()
	var results := []
	probing = true
	for step in 20:
		await _begin()
		await _respawn_at(3)
		results.append(await _play_lift(step / 20.0))
		await release_inputs()
	probing = false
	var saw := _saw_near(Vector2(139, 34))
	var band := _band(results, roundi(LIFT_SAW_FRAC * 20.0))
	var safe := results.count(true)
	print("SWEEP lift ", results)
	metric("lift_band_seconds", snappedf(band / 20.0 * saw.cycle_length() / saw.speed, 0.01))
	metric("lift_safe_share", snappedf(safe / 20.0, 0.01))
	check(band >= 4, "the scripted hook-up sits in a safe band of only %d twentieths of the saw cycle" % band)
	await _finish()


## SP3 margin: how late in the jump at the spike pit the shelf crate may still be hooked, in ticks after take-off.
func test_margin_crane_shot() -> void:
	await _begin()
	var results := []
	probing = true
	for delay in range(0, 30, 2):
		await _begin()
		await _respawn_at(2)
		player().teleport(Vector2(100.5 * T, 51 * T - FEET))
		await physics_frames(5)
		results.append(await _play_crane_swing(delay))
		await release_inputs()
	probing = false
	print("SWEEP crane ", results)
	var band := _band(results, int(CRANE_SHOT_DELAY / 2.0))
	metric("crane_shot_band_seconds", snappedf(_seconds(band * 2), 0.01))
	check(band >= 5, "the crane shot is good for only %d steps of 2 ticks" % band)
	await _finish()


func test_first_throw() -> void:
	await _begin()
	await _respawn_at(5)
	var started := Engine.get_physics_frames()
	check(await _play_first_throw(), "the first throw is played through %s" % _where())
	check(deaths == 0, "no deaths on the first throw (%d)" % deaths)
	metric("first_throw_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_stack() -> void:
	await _begin()
	await _respawn_at(6)
	var started := Engine.get_physics_frames()
	check(await _play_stack(), "the stack is played through %s" % _where())
	check(deaths == 0, "no deaths in the stack (%d)" % deaths)
	metric("stack_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_breakout() -> void:
	await _begin()
	await _respawn_at(6)
	player().teleport(Vector2(216.5 * T, -12 * T - FEET))
	await physics_frames(5)
	var started := Engine.get_physics_frames()
	check(await _play_breakout(), "the breakout is played through %s" % _where())
	check(deaths == 0, "no deaths in the breakout (%d)" % deaths)
	metric("breakout_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_relay() -> void:
	await _begin()
	await _respawn_at(7)
	var started := Engine.get_physics_frames()
	check(await _play_relay(), "the relay is played through %s" % _where())
	check(deaths == 0, "no deaths on the relay (%d)" % deaths)
	metric("relay_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


func test_last_line() -> void:
	await _begin()
	await _respawn_at(8)
	var started := Engine.get_physics_frames()
	check(await _play_last_line(), "the last line is played through %s" % _where())
	check(deaths == 0, "no deaths on the last line (%d)" % deaths)
	metric("last_line_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	await _finish()


## SP6 margin: how early and how late on the up-stroke the first throw may let go, in tenths of the stroke.
func test_margin_first_throw() -> void:
	var fracs := [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95]
	var results := await _sweep(func(f: float) -> bool: return await _play_first_throw(f), fracs, 5)
	print("SWEEP first throw ", results)
	var band := _band(results, fracs.find(THROW_FRAC))
	metric("first_throw_frac_band", band)
	check(band >= 5, "the first throw lands from only %d release points" % band)
	await _finish()


## SP7 margin: the same for both throws of the stack, with the girder landing steered.
func test_margin_stack() -> void:
	var fracs := [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95]
	var results := await _sweep(func(f: float) -> bool: return await _play_stack(f), fracs, 6)
	print("SWEEP stack ", results)
	var band := _band(results, fracs.find(THROW_FRAC))
	metric("stack_frac_band", band)
	check(band >= 5, "the stack works from only %d release points" % band)
	await _finish()


## SP8 margin: how early in the last throw the point over the cliff may be shot, by the player's rising speed.
func test_margin_breakout() -> void:
	var speeds := [-550.0, -500.0, -450.0, -400.0, -350.0, -300.0, -250.0, -200.0, -150.0]
	var results := await _sweep(func(v: float) -> bool: return await _play_breakout(BREAKOUT_TICKS, v), speeds, 6, Vector2(216.5, -12))
	print("SWEEP breakout ", results)
	var band := _band(results, speeds.find(BREAKOUT_SHOT_VY))
	metric("breakout_shot_band_seconds", snappedf(band * 50.0 / 980.0, 0.01))
	check(band >= 3, "the breakout shot works in a band of only %d steps of 50 px/s" % band)
	await _finish()


## SP9 margin: how far past the top of its stroke the gap saw may be when the player crosses, in px.
func test_margin_relay() -> void:
	var leads := [10.0, 30.0, 50.0, 70.0, 90.0, 110.0, 130.0, 150.0]
	var results := await _sweep(func(l: float) -> bool: return await _play_relay(l), leads, 7)
	print("SWEEP relay ", results)
	var band := _band(results, leads.find(RELAY_SAW_LEAD))
	metric("relay_saw_band_px", band * 20)
	metric("relay_saw_band_seconds", snappedf(band * 20.0 / _saw_near(Vector2(275, -47)).speed, 0.01))
	check(band >= 2, "the relay crossing is safe for only %d steps of 20 px" % band)
	await _finish()


## SP10 margin: the shot at the one-shot point by rising speed, and how long the player may hang before letting go.
func test_margin_last_line() -> void:
	var speeds := [-550.0, -500.0, -450.0, -400.0, -350.0, -300.0, -250.0, -200.0, -150.0, -100.0, -50.0]
	var results := await _sweep(func(v: float) -> bool: return await _play_last_line(0, v), speeds, 8)
	print("SWEEP last line shot ", results)
	var band := _band(results, speeds.find(BREAKOUT_SHOT_VY))
	metric("last_line_shot_band_seconds", snappedf(band * 50.0 / 980.0, 0.01))
	var holds := [15, 30, 45, 60, 90, 120]
	var hung := await _sweep(func(t: int) -> bool: return await _play_last_line(t), holds, 8)
	print("SWEEP last line hold ", hung)
	metric("last_line_hold_band", _band(hung, holds.find(LAST_LINE_TICKS)))
	check(band >= 3, "the last shot works in a band of only %d steps" % band)
	await _finish()


func _play_exit(reached: Array) -> bool:
	_hold(1)
	var ok := await _until(func() -> bool: return reached[0], 240)
	_hold(0)
	return ok


func test_structure() -> void:
	await _begin()
	check(level is LevelManager, "the root is a LevelManager")
	check(level.level_name == "Level 08", "level name (got '%s')" % level.level_name)
	check(level.next_level_path == "", "Level 8 ends the game until the levels are chained")
	var exit: Node = level.get_node_or_null("LevelDoneArea")
	check(exit != null and exit.is_final_level, "has an exit marked final")
	check(exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit stands on the last platform")
	check(level.get_node("Checkpoints").get_child_count() == CHECKPOINT_CELLS.size(), "%d checkpoints" % CHECKPOINT_CELLS.size())
	for i in CHECKPOINT_CELLS.size():
		check(_checkpoints()[i].global_position.distance_to(CHECKPOINT_CELLS[i] * T) < 12.0, "checkpoint %d is where the route expects it" % (i + 1))
	var kinds := {
		"rail hooks": func(n: Node) -> bool: return n is RailHook,
		"waiting rail hooks": func(n: Node) -> bool: return n is RailHook and n.mode == RailHook.Mode.RIDE,
		"switched rail hooks": func(n: Node) -> bool: return n is RailHook and n.channel != "",
		"hook crates": func(n: Node) -> bool: return n is HookCrate,
		"plain hook points": func(n: Node) -> bool: return n is HookPoint and n.get_parent() is not Node2D and not n.is_fragile(),
		"one-shot hook points": func(n: Node) -> bool: return n is HookPoint and n.is_fragile() and n.one_time_use_chance == 1.0,
		"pressure plates": func(n: Node) -> bool: return n is SwitchPlate,
		"rail saws": func(n: Node) -> bool: return n is RailSaw,
		"spitters": func(n: Node) -> bool: return n is Enemy,
	}
	for kind: String in kinds:
		check(_count(kinds[kind]) > 0, "the level has %s" % kind)
	var gamble := _count(func(n: Node) -> bool: return n is HookPoint and n.is_fragile() and n.one_time_use_chance < 1.0)
	check(gamble == 0, "no hook point breaks by chance (%d do)" % gamble)
	var background: Node = level.get_node("Background")
	check(background.scenery == 0 and background.zone_scenery == 1 and is_finite(background.zone_below), "cave scenery below the surface, sky above")
	await _finish()


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await _begin()
	for i in range(1, CHECKPOINT_CELLS.size() + 1):
		await _respawn_at(i)
		var spot := player().global_position
		await physics_frames(_ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [i, deaths])
		check(player().global_position.distance_to(spot) < 8.0, "nothing moves the player off checkpoint %d" % i)
		check(level._current_checkpoint == _checkpoints()[i - 1].get_path(), "checkpoint %d stays the respawn point" % i)
	await _finish()


func _rail_at_rest(rail: RailHook) -> bool:
	return rail._tick < 30 and (rail.mode == RailHook.Mode.CYCLE or rail._distance == 0.0) and not rail.is_ridden()


func test_objects_come_back_after_a_death() -> void:
	await _begin()
	var homes := {}
	for crate: HookCrate in level.get_node("Crates").get_children():
		homes[crate] = crate.home
	await _respawn_at(2)
	var step := _crate_near(Vector2(72, 56))
	check(await _play_crane_step(), "the crane step is played through %s" % _where())
	check(step.global_position.distance_to(homes[step]) > 100.0, "the step crate was pulled to the wall")
	await _die_and_return()
	check(step.global_position.distance_to(homes[step]) < 2.0, "the step crate is home again after a death before checkpoint 3")
	check(await _play_crane_step() and await _play_crane_swing(), "the crane is played through %s" % _where())
	await _stand_at(131.5)
	await physics_frames(5)
	check(level._current_checkpoint == _checkpoints()[2].get_path(), "the walk from the crane takes checkpoint 3")
	var left := {}
	for crate: HookCrate in homes:
		left[crate] = crate.global_position
	await _die_and_return()
	for crate: HookCrate in homes:
		check(crate.global_position.distance_to(left[crate]) < 2.0, "checkpoint 3 keeps a crate where the player left it (%s)" % (crate.global_position / T))
	await _respawn_at(4)
	var counter := _crate_near(Vector2(158, 22))
	var rail := _rail_near(Vector2(174, 23))
	check(await _place_the_counterweight(), "the counterweight is placed %s" % _where())
	await physics_frames(60)
	await _die_and_return()
	check(not _plate().is_on() and not rail.active, "the plate lets go and the rail stops after a death before checkpoint 5")
	check(counter.global_position.distance_to(homes[counter]) < 2.0, "the counterweight crate is back on its shelf")
	check(_rail_at_rest(rail), "the switched rail is back at its start")
	check(await _play_counterweight(), "the counterweight is played through %s" % _where())
	await _die_and_return()
	check(_plate().is_on() and rail.active and counter.global_position.distance_to(homes[counter]) > 8.0,
			"checkpoint 5 keeps the crate on the plate, so the rail keeps running")
	await _respawn_at(8)
	var one_shot := _point_near(Vector2(348, -62))
	check(await _play_last_line(), "the last line is played through %s" % _where())
	await physics_frames(30)
	check(not is_instance_valid(one_shot) or one_shot.is_queued_for_deletion(), "the one-shot point broke after the swing")
	await _die_and_return()
	var again := _point_near(Vector2(348, -62))
	check(again != null and again.global_position.distance_to(Vector2(348, -62) * T) < 24.0 and again.is_fragile(), "the one-shot point is back after a death")
	for each: RailHook in _rails():
		if each.channel == "":
			check(_rail_at_rest(each), "rail at %s restarted after the death" % (each.global_position / T).round())
	await _finish()


## The shelf crate can be pulled into the spike pit from the wall top; dying in the pit is the way back and it brings the crate home.
func test_softlock_crane_crate_in_the_pit() -> void:
	await _begin()
	await _respawn_at(2)
	var crate := _crate_near(CRANE_CRATE)
	check(await _play_crane_step(), "set up: the crane step %s" % _where())
	await _stand_at(106.2)
	await _shoot(crate.global_position)
	check(await _hooked_within(45) and hook.is_pulling(), "the shelf crate reels in from the wall top")
	await _until(func() -> bool: return crate.global_position.x < 119.0 * T, 300)
	await _drop_the_crate()
	await physics_frames(90)
	check(crate.global_position.y > 52.0 * T and crate.global_position.x < 120.0 * T, "the crate fell into the pit (%s)" % (crate.global_position / T))
	_hold(1)
	await _until(func() -> bool: return deaths > 0, 240)
	_hold(0)
	check(deaths > 0, "walking into the pit kills")
	await _wait_alive()
	check(crate.global_position.distance_to(crate.home) < 2.0 and crate.home.distance_to(CRANE_CRATE * T + Vector2(HookCrate.HALF, 0)) < 24.0,
			"the death put the crate back on the shelf (%s)" % (crate.global_position / T))
	await _finish()


## Without the shelf crate the spike pit is too wide to jump: a full run-up from the wall top lands in the spikes.
func test_softlock_crane_pit_needs_the_crate() -> void:
	await _begin()
	await _respawn_at(2)
	check(await _play_crane_step(), "set up: the crane step %s" % _where())
	await _stand_at(97.5)
	_hold(1)
	await _until(func() -> bool: return _cell().x >= 106.4, 120)
	await _jump()
	for i in 120:
		await physics_frames(1)
		_release_jump_after_the_peak()
		if deaths > 0 or (i > 5 and player().is_on_floor()):
			break
	_hold(0)
	check(deaths > 0 or _cell().x < 120.0, "a running jump over the pit does not reach the shelf (%s)" % _where())
	await _finish()


## The counterweight crate cannot be pulled away from the far ledge, and a crate left short of the plate can always be pulled again.
func test_softlock_counterweight_crate_stays_reachable() -> void:
	await _begin()
	await _respawn_at(4)
	check(await _play_counterweight(), "set up: the counterweight %s" % _where())
	var crate := _crate_near(Vector2(158, 22))
	var resting := crate.global_position
	await _shoot(crate.global_position)
	await _hooked_within(45)
	await release_inputs()
	await physics_frames(30)
	off_screen_shots = 0
	check(crate.global_position.distance_to(resting) < 2.0, "a shot from the far ledge does not move the crate off the plate")
	await _begin()
	await _respawn_at(4)
	crate = _crate_near(Vector2(158, 22))
	var still := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.y > 28.0 * T
	await _stand_at(168.0)
	await _shoot(crate.global_position)
	check(await _hooked_within(45) and hook.is_pulling(), "the crate reels in from short of the plate")
	await _until(still, 300)
	await _drop_the_crate()
	check(not _plate().is_on() and crate.global_position.x < 168.0 * T, "the crate rests short of the plate (%.2f)" % (crate.global_position.x / T))
	await _stand_at((_plate().global_position.x + HookCrate.HALF + HookCrate.PLAYER_HALF + crate.stop_gap) / T)
	await _shoot(crate.global_position)
	check(await _hooked_within(45) and hook.is_pulling(), "the crate can be reeled again from beside the plate")
	await physics_frames(10)
	await _until(still, 300)
	await _drop_the_crate()
	check(_plate().is_on(), "a second pull puts it on the plate (crate %.2f)" % (crate.global_position.x / T))
	await _finish()


## The point over the cliff is out of reach from the top ledge, so the last throw cannot be skipped.
func test_softlock_breakout_hook_needs_the_throw() -> void:
	await _begin()
	await _respawn_at(6)
	var point := _point_near(Vector2(229, -38))
	var hooked := 0
	for x in [213.5, 216.5, 219.5, 222.5, 225.5]:
		player().teleport(Vector2(x * T, -12 * T - FEET))
		await physics_frames(10)
		await _shoot(_bite(point))
		if await _hooked_within(40):
			hooked += 1
		await release_inputs()
		await physics_frames(10)
	off_screen_shots = 0
	check(hooked == 0, "the point over the cliff was hooked from the top ledge %d times" % hooked)
	await _finish()


func test_launcher_opens_level_8_without_recording_times() -> void:
	var launcher: Node = load(LAUNCHER).instantiate()
	get_tree().root.add_child(launcher)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == LEVEL, "the launcher opens Level 8 (got %s)" % get_tree().current_scene.scene_file_path)
	check(LeaderboardManager.was_skipped(), "a run started from the launcher records no times")
	await physics_frames(30)
	launcher.queue_free()
	LeaderboardManager.clear_skip_detection()


## The relay screen (three carriages, two saws, a Spitter, a spike floor) is the busiest: wall time per headless frame while it is played.
func test_frame_cost_of_the_relay() -> void:
	await _begin()
	await _respawn_at(7)
	var stats := {"worst": 0.0, "total": 0.0, "ticks": 0, "playing": true}
	var measure := func() -> void:
		var last := Time.get_ticks_usec()
		while stats.playing:
			await get_tree().physics_frame
			var now := Time.get_ticks_usec()
			var cost := (now - last) / 1000.0
			last = now
			stats.worst = maxf(stats.worst, cost)
			stats.total += cost
			stats.ticks += 1
	measure.call()
	check(await _play_relay(), "the relay is played through %s" % _where())
	stats.playing = false
	await physics_frames(2)
	var worst: float = stats.worst
	var total: float = stats.total
	var ticks: int = stats.ticks
	metric("relay_frame_ms_mean", snappedf(total / maxi(ticks, 1), 0.001))
	metric("relay_frame_ms_worst", snappedf(worst, 0.001))
	check(total / maxi(ticks, 1) < 4.0, "the relay costs %.2f ms per headless frame" % (total / maxi(ticks, 1)))
	await _finish()


## The Spitter by the relay decides when it shoots from where the player is: replay the relay several times and count.
func test_relay_runs_past_the_spitter() -> void:
	var passed := 0
	for run in SPREAD_RUNS:
		await _begin()
		await _respawn_at(7)
		for wait in run * 7:
			await physics_frames(1)
		probing = true
		if await _play_relay() and deaths == 0:
			passed += 1
		probing = false
		await release_inputs()
	metric("relay_runs_passed", "%d/%d" % [passed, SPREAD_RUNS])
	check(passed == SPREAD_RUNS, "the relay passed %d of %d runs" % [passed, SPREAD_RUNS])
	await _finish()


func test_full_run() -> void:
	await _begin()
	check(Engine.get_physics_frames() - loaded_at < START_TICKS, "the graphs are ready before the run starts (%d ticks)" % (Engine.get_physics_frames() - loaded_at))
	while Engine.get_physics_frames() - loaded_at < START_TICKS:
		await get_tree().physics_frame
	var reached := _arm_the_exit()
	var started := Engine.get_physics_frames()
	var splits := {}
	var pieces := [
		["first car", _play_first_car], ["changeover", _play_changeover], ["crane step", _play_crane_step],
		["crane swing", _play_crane_swing], ["lift", _play_lift], ["counterweight", _play_counterweight],
		["first throw", _play_first_throw], ["stack", _play_stack], ["breakout", _play_breakout],
		["relay", _play_relay], ["last line", _play_last_line], ["exit", _play_exit.bind(reached)],
	]
	var done := true
	for piece: Array in pieces:
		var at := Engine.get_physics_frames()
		done = done and check(await piece[1].call(), "full run: %s %s" % [piece[0], _where()])
		splits[piece[0]] = snappedf(_seconds(Engine.get_physics_frames() - at), 0.1)
		if not done:
			break
	check(deaths == 0, "full run without a death (%d)" % deaths)
	check(level._current_checkpoint == _checkpoints()[-1].get_path(), "the run took the last checkpoint on the way")
	metric("full_run_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("full_run_splits", str(splits))
	await _finish()
