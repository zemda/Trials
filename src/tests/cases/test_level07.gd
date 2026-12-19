extends TrialsTest
## Level 7 "Works": every room played from its checkpoint with the real input actions and real enemies, then the whole run.

const LEVEL := "res://levels/level07/Level07.tscn"
const LAUNCHER := "res://levels/level07/level07_launcher.tscn"
const T := 16.0
const CHECKPOINT_CELLS := [Vector2(60.5, 11), Vector2(48.5, 44), Vector2(102.5, 42), Vector2(131.5, 42), Vector2(155.5, 42), Vector2(204.5, 42), Vector2(243.5, 42), Vector2(236.5, 26)]

var level: LevelManager
var deaths := 0
var loaded_at := 0
var trace := false
var ferry_margin := -1
var step_slack := -1
var echo_gap := INF
var room := 0
var frame_costs := {}
var physics_started := -1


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
	var exit: Node2D = level.get_node_or_null("LevelDoneArea") if is_instance_valid(level) else null
	if exit != null and player().global_position.distance_to(exit.global_position) < 8.0 * T:
		player().teleport(_checkpoints()[0].global_position)
		await physics_frames(4)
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
		if i == 8 and not checkpoint._is_active:
			checkpoint._activate()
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
	for ram: Ram in _rams():
		if ram.global_position.distance_to(player().global_position) < 500.0:
			parts.append("ram %s %s" % [(ram.global_position / T).snapped(Vector2(0.1, 0.1)), ram.state_name()])
	for trap in level.get_node("Traps").get_children():
		if trap is Crusher and absf(trap.global_position.x - player().global_position.x) < 200.0:
			parts.append("K%.0f %d %.0f" % [trap.global_position.x / T, trap.state, trap.travel])
	for node in get_tree().get_nodes_in_group("switch_driven"):
		if node is SwitchBarrier and level.is_ancestor_of(node) and absf(node.global_position.x - player().global_position.x) < 600.0:
			parts.append("G%s %.0f" % [node.channel, node.length_px()])
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if level.is_ancestor_of(node) and absf(node.global_position.x - player().global_position.x) < 600.0:
			parts.append("%s%s %s" % ["t" if node is SwitchTarget else "p", node.channel, node.is_on()])
	var bomber := _bomber()
	if bomber != null:
		parts.append("A %s %s" % [(bomber.global_position / T).snapped(Vector2(0.1, 0.1)), bomber.fsm.current_state.name if bomber.get("fsm") else "?"])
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
	await between_ticks()
	press("move_up")
	for i in 6:
		await physics_frames(1)
		if player().velocity.y < 0.0:
			break


func _release_jump_after_the_peak() -> void:
	if player().velocity.y > 0.0:
		release("move_up")


## Steps physics until `done` returns true; false on death or timeout.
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


func _rams() -> Array:
	return get_tree().get_nodes_in_group(Ram.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _ram_near(cell: Vector2) -> Ram:
	var best: Ram = null
	for ram: Ram in _rams():
		if best == null or ram.home.distance_to(cell * T) < best.home.distance_to(cell * T):
			best = ram
	return best


func _gate(channel: String) -> SwitchBarrier:
	for node in get_tree().get_nodes_in_group("switch_driven"):
		if node is SwitchBarrier and node.channel == channel and level.is_ancestor_of(node):
			return node
	return null


func _plate(channel: String) -> SwitchPlate:
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if node is SwitchPlate and node.channel == channel and level.is_ancestor_of(node):
			return node
	return null


func _plates(channel: String) -> Array:
	var found := []
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if node is SwitchPlate and node.channel == channel and level.is_ancestor_of(node):
			found.append(node)
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	return found


## Pixels a body could still pass under a vertical gate, from its top.
func _gate_gap(gate: SwitchBarrier) -> float:
	return gate.tiles * T - gate.length_px()


## Jumps when the charging ram's head is `lead` px away; true once it has passed underneath without a hit.
func _jump_the_charge(ram: Ram, lead := 100.0, max_frames := 300) -> bool:
	var coming := func() -> bool:
		if not ram.is_charging():
			return false
		var head: float = ram.global_position.x + ram.charge_direction * Ram.HALF_WIDTH
		return (player().global_position.x - head) * ram.charge_direction < lead
	if not await _until(coming, max_frames):
		return check(false, "the ram charges at the player %s (%s)" % [_where(), ram.state_name()])
	await _jump()
	var hits: int = ram.hits
	var passed := func() -> bool: return (ram.global_position.x - player().global_position.x) * ram.charge_direction > Ram.HALF_WIDTH + 8.0
	if not await _until(passed, 120):
		return check(false, "the charge passes under the player %s" % _where())
	return check(ram.hits == hits, "the jump clears the charge")


## Holds left or right so the horizontal speed heads for `target_x` and settles there.
func _steer(target_x: float, top_speed := 220.0) -> void:
	var wanted := clampf((target_x - player().global_position.x) * 10.0, -top_speed, top_speed)
	var speed := player().velocity.x
	_hold(1 if speed < wanted - 8.0 else (-1 if speed > wanted + 8.0 else 0))


## Stands still `gap` px beside the ram and jumps onto its back: toward it for 18 ticks, then drifting to a stop over the middle.
func _hop_onto(ram: Ram, gap := 26.0, max_frames := 90) -> bool:
	var side: float = signf(player().global_position.x - ram.global_position.x)
	if side == 0.0:
		side = -1.0
	var spot: float = ram.global_position.x + side * gap
	var stand := func() -> bool:
		_steer(spot)
		return absf(player().global_position.x - spot) < 2.0 and absf(player().velocity.x) < 10.0
	if not player().is_on_floor() or not await _until(stand, 240):
		return check(false, "stand beside the ram %s" % _where())
	await _stop(2)
	_hold(-int(side))
	await _jump()
	var ticks := [0]
	var on_back := func() -> bool:
		ticks[0] += 1
		if ticks[0] >= 16:
			_hold(0)
		return ram.carries(player())
	if not await _until(on_back, max_frames):
		return check(false, "hop onto the ram's back %s (%s)" % [_where(), ram.state_name()])
	_hold(0)
	return true


## Taps toward `direction` two ticks at a time until `done`, so the player creeps without sliding.
func _inch(done: Callable, max_frames: int, direction := 1) -> bool:
	for i in max_frames:
		if done.call():
			_hold(0)
			return true
		_hold(direction if i % 4 < 2 else 0)
		await physics_frames(1)
		_trace()
		if deaths > 0:
			break
	_hold(0)
	return done.call()


## A short hop back onto the ram's back from just in front of it, quick enough to land during the wind-up.
func _short_hop_onto(ram: Ram, max_frames := 40) -> bool:
	var toward := 1 if ram.global_position.x > player().global_position.x else -1
	_hold(toward)
	await _jump()
	var ticks := [0]
	var on_back := func() -> bool:
		ticks[0] += 1
		if ticks[0] == 5:
			release("move_up")
		if (ram.global_position.x - player().global_position.x) * toward < 8.0:
			_hold(0)
		return ram.carries(player())
	var landed := await _until(on_back, max_frames)
	_hold(0)
	return landed


## From the floor beside a dazed ram: hop onto its back, then jump on toward `direction` onto `row`.
func _climb_the_ram(ram: Ram, direction: int, row: float, min_x: float, max_x: float) -> bool:
	if not await _hop_onto(ram):
		return false
	await _stop(4)
	_hold(direction)
	await _jump()
	return await _until_landed(row, min_x, max_x, 120)


## R1: drop into the pen, jump the charge, climb the dazed ram onto the ledge and leave right.
func _play_step() -> bool:
	var ram := _ram_near(Vector2(8, 15))
	if not await _run_to(20.2):
		return check(false, "step: reach the hole %s" % _where())
	await _stop()
	if not await _until_landed(16, 17.0, 23.0, 120):
		return check(false, "step: drop into the pen %s" % _where())
	if not await _jump_the_charge(ram):
		return false
	if not await _until(func() -> bool: return ram.is_stunned(), 180):
		return check(false, "step: the ram dazes itself on the ledge (%s)" % ram.state_name())
	var crashed_at := Engine.get_physics_frames()
	if not await _climb_the_ram(ram, 1, 11, 37.0, 46.0):
		return check(false, "step: climb the ram onto the ledge %s" % _where())
	step_slack = crashed_at + ram.stun_ticks() + 27 - Engine.get_physics_frames()
	return await _run_to(50.0)


## R2: drop in front of the ram, jump its charge through the bricks, then race up the stairs and out of the door it holds.
func _play_weigh() -> Dictionary:
	var result := {"done": false, "margin": -1}
	var ram := _ram_near(Vector2(66, 21))
	var door := _gate("weigh")
	if not await _run_to(78.2):
		check(false, "weigh-in: reach the hole %s" % _where())
		return result
	await _stop()
	if not await _until_landed(22, 74.0, 82.0, 120):
		check(false, "weigh-in: drop into the hall %s" % _where())
		return result
	if not await _jump_the_charge(ram):
		return result
	if not await _until_landed(22, 60.0, 85.0, 120):
		check(false, "weigh-in: land after the charge %s" % _where())
		return result
	if not await _run_and_jump_at(60.6, -1):
		return result
	if not await _until_landed(19, 55.5, 59.0, 120):
		check(false, "weigh-in: up the first step %s" % _where())
		return result
	if not await _run_and_jump_at(57.0, -1):
		return result
	if not await _until_landed(16, 51.5, 56.0, 120):
		check(false, "weigh-in: up the second step %s" % _where())
		return result
	if not await _until(func() -> bool: return _gate_gap(door) >= 32.0, 300):
		check(false, "weigh-in: the dazed ram opens the door (%s, gap %.0f)" % [ram.state_name(), _gate_gap(door)])
		return result
	if not await _run_to(50.4, -1, 120):
		check(false, "weigh-in: through the door %s" % _where())
		return result
	var passed_at := Engine.get_physics_frames()
	_hold(-1)
	await _until(func() -> bool: return _gate_gap(door) < 31.0, 400)
	result["margin"] = Engine.get_physics_frames() - passed_at
	if not await _until_landed(44, 46.0, 49.0, 200):
		check(false, "weigh-in: down the shaft %s" % _where())
		return result
	result["done"] = true
	return result


func _crusher_near(cell: Vector2) -> Crusher:
	var best: Crusher = null
	for trap in level.get_node("Traps").get_children():
		if trap is Crusher and (best == null or trap.global_position.distance_to(cell * T) < best.global_position.distance_to(cell * T)):
			best = trap
	return best


## R3: climb the blind ram from behind, step off its nose on the first crusher's slam, hop back on and ride to the sill.
func _play_ferry() -> bool:
	var ram := _ram_near(Vector2(56, 43))
	var first := _crusher_near(Vector2(67, 37))
	if not await _run_to(52.0):
		return check(false, "ferry: walk up behind the ram %s" % _where())
	if not await _hop_onto(ram):
		return check(false, "ferry: climb onto the ram from behind %s (%s)" % [_where(), ram.state_name()])
	await _stop(4)
	if not check(ram.state_name() == &"IDLE", "ferry: the blind ram ignores a rider (%s)" % ram.state_name()):
		return false
	var nose: float = ram.global_position.x + Ram.HALF_WIDTH
	if not await _inch(func() -> bool: return player().global_position.x >= nose + 4.0, 120):
		return check(false, "ferry: inch to the ram's nose %s" % _where())
	if not await _until(func() -> bool: return first.state == Crusher.State.WARN and first.state_ticks() == first.warn_ticks() - 14, 400):
		return check(false, "ferry: the first crusher winds up")
	if not await _inch(func() -> bool: return not ram.carries(player()), 30):
		return check(false, "ferry: step off the nose %s" % _where())
	if not await _until(func() -> bool: return player().is_on_floor(), 60):
		return check(false, "ferry: land in front of the ram %s" % _where())
	if not await _until(func() -> bool: return ram.state_name() == &"WINDUP", 30):
		return check(false, "ferry: the ram paws at the player in front (%s)" % ram.state_name())
	if not await _short_hop_onto(ram):
		return check(false, "ferry: hop back on during the wind-up %s (%s)" % [_where(), ram.state_name()])
	if not check(ram.state_name() == &"WINDUP", "ferry: back on before the charge (%s)" % ram.state_name()):
		return false
	var crushers: Array = level.get_node("Traps").get_children().filter(func(n: Node) -> bool: return n is Crusher \
			and absf(n.global_position.y - 36.0 * T) < 3.0 * T and n.global_position.x > 60.0 * T and n.global_position.x < 90.0 * T)
	var watch := _crusher_watch(crushers, 44.0 * T - 71.0)
	if not await _until(func() -> bool: return watch.call() and (ram.is_stunned() or ram.is_dead()), 200):
		return check(false, "ferry: the ride ends at the sill %s (%s)" % [_where(), ram.state_name()])
	if not check(ram.is_stunned(), "ferry: the ram survives the crushers (%s)" % ram.state_name()):
		return false
	_hold(1)
	if not await _until(func() -> bool: return watch.call() and _landed_on(42, 90.0, 99.0), 120):
		return false
	await _until(func() -> bool: return watch.call() and _crusher_margin(crushers) >= 0, 150)
	ferry_margin = _crusher_margin(crushers)
	return true



## Logs, every call, when the rider enters and leaves the column under each crusher and when its face is lower than
## `head_y`; always returns true so it can ride along inside a wait condition.
func _crusher_watch(crushers: Array, head_y: float) -> Callable:
	for crusher: Crusher in crushers:
		crusher.set_meta(&"low_before", -1)
		crusher.set_meta(&"enter", -1)
		crusher.set_meta(&"leave", -1)
		crusher.set_meta(&"low_after", -1)
	return func() -> bool:
		var frame := Engine.get_physics_frames()
		for crusher: Crusher in crushers:
			var face := crusher.face_point()
			var low := face.y > head_y
			var over := absf(player().global_position.x - face.x) < crusher.pixel_size().x * 0.5 + 7.0
			if over:
				if crusher.get_meta(&"enter") < 0:
					crusher.set_meta(&"enter", frame)
				crusher.set_meta(&"leave", frame)
				if low:
					crusher.set_meta(&"hit", frame)
			elif crusher.get_meta(&"enter") < 0:
				if low:
					crusher.set_meta(&"low_before", frame)
			elif low and crusher.get_meta(&"low_after") < 0:
				crusher.set_meta(&"low_after", frame)
		return true


## The smallest number of ticks between a crusher face being low and the rider under it, or -1 while one is unknown.
func _crusher_margin(crushers: Array) -> int:
	var margin := 1 << 30
	for crusher: Crusher in crushers:
		if crusher.has_meta(&"hit") or crusher.get_meta(&"enter") < 0 or crusher.get_meta(&"low_after") < 0:
			return -1
		margin = mini(margin, crusher.get_meta(&"enter") - crusher.get_meta(&"low_before"))
		margin = mini(margin, crusher.get_meta(&"low_after") - crusher.get_meta(&"leave"))
	return margin


## Steers onto `cell_x` and stands still there.
func _settle_at(cell_x: float, max_frames := 240) -> bool:
	var stand := func() -> bool:
		_steer(cell_x * T)
		return absf(player().global_position.x - cell_x * T) < 2.0 and absf(player().velocity.x) < 10.0
	var settled := await _until(stand, max_frames)
	_hold(0)
	return settled


## Ticks a body that has just passed `gate` keeps before its gap drops below a player's height.
func _door_margin(gate: SwitchBarrier, max_frames := 400) -> int:
	var passed_at := Engine.get_physics_frames()
	await _until(func() -> bool: return _gate_gap(gate) < 31.0, max_frames)
	return Engine.get_physics_frames() - passed_at


## R4: stand on the plate for `stand` seconds, run, and pass the door while the echo stands where you stood.
func _play_shrine(stand := 1.0) -> Dictionary:
	var result := {"done": false, "margin": -1}
	var plate := _plate("shrine")
	var door := _gate("shrine")
	if not await _settle_at(110.5):
		check(false, "shrine: stand on the plate %s" % _where())
		return result
	if not check(plate.is_on(), "shrine: the plate is down under the player"):
		return result
	await physics_frames(_ticks(stand))
	if not await _run_to(126.5, 1, 240):
		check(false, "shrine: through the door the echo holds %s (gap %.0f)" % [_where(), _gate_gap(door)])
		return result
	result["margin"] = await _door_margin(door)
	if not await _run_to(130.0):
		check(false, "shrine: past the ward %s" % _where())
		return result
	result["done"] = true
	return result


## R5: stand on the first plate, leap the pits to the second and step through when the echo presses the first.
func _play_pair(stand := 0.6) -> Dictionary:
	var result := {"done": false, "margin": -1}
	var door := _gate("pair")
	if not await _settle_at(137.5):
		check(false, "pair: stand on the first plate %s" % _where())
		return result
	await physics_frames(_ticks(stand))
	if not await _run_and_jump_at(139.4):
		return result
	if not await _until_landed(42, 148.5, 150.0, 90):
		check(false, "pair: land on the second plate %s" % _where())
		return result
	if not await _until(func() -> bool: return _gate_gap(door) >= 32.0, 120):
		check(false, "pair: both plates open the door (gap %.0f)" % _gate_gap(door))
		return result
	var open_at := Engine.get_physics_frames()
	var first: SwitchPlate = _plates("pair")[0]
	if not await _run_to(151.5, 1, 60):
		check(false, "pair: through the door %s" % _where())
		return result
	await _until(func() -> bool: return not first.is_on(), 200)
	result["margin"] = Engine.get_physics_frames() - open_at
	if not await _run_to(155.0):
		check(false, "pair: past the ward %s" % _where())
		return result
	result["done"] = true
	return result


## Steps off the nose of a ram the player stands on and hops back on while it paws, so it charges with the rider.
func _provoke_and_ride(ram: Ram) -> bool:
	var nose: float = ram.global_position.x + Ram.HALF_WIDTH
	for i in 12:
		if player().global_position.x >= nose - 6.0:
			break
		_hold(1)
		await physics_frames(4)
		_hold(0)
		await physics_frames(4)
	if not await _inch(func() -> bool: return player().global_position.x >= nose + 4.0, 120):
		return check(false, "inch to the ram's nose %s" % _where())
	if not await _inch(func() -> bool: return not ram.carries(player()), 30):
		return check(false, "step off the nose %s" % _where())
	if not await _until(func() -> bool: return player().is_on_floor(), 60):
		return check(false, "land in front of the ram %s" % _where())
	if not await _until(func() -> bool: return ram.state_name() == &"WINDUP", 30):
		return check(false, "the ram paws at the player in front (%s)" % ram.state_name())
	if not await _short_hop_onto(ram):
		return check(false, "hop back on during the wind-up %s (%s)" % [_where(), ram.state_name()])
	return check(ram.state_name() == &"WINDUP", "back on before the charge (%s)" % ram.state_name())


## R6: stand on the plate behind the blind ram, ride it down the lane and through the gate while the echo stands on the plate.
func _play_relay(stand := 2.0) -> Dictionary:
	var result := {"done": false, "early": -1, "late": -1}
	var ram := _ram_near(Vector2(166, 43))
	var plate := _plate("relay")
	var gate := _gate("relay")
	if not await _run_to(159.3):
		check(false, "relay: walk into the hall %s" % _where())
		return result
	_hold(0)
	if not await _until_landed(44, 159.0, 165.0, 90):
		check(false, "relay: drop to the floor %s" % _where())
		return result
	if not await _settle_at(164.5):
		check(false, "relay: stand on the plate %s" % _where())
		return result
	if not check(plate.is_on(), "relay: the plate is down"):
		return result
	await physics_frames(_ticks(stand))
	if not await _hop_onto(ram, 32.0):
		return result
	await _stop(4)
	if not await _provoke_and_ride(ram):
		return result
	var clear := [-1, -1, -1]
	var watch := func() -> bool:
		var frame := Engine.get_physics_frames()
		if clear[0] < 0 and gate.length_px() <= 25.0:
			clear[0] = frame
		if clear[1] < 0 and player().global_position.x + 7.0 >= 190.0 * T:
			clear[1] = frame
		if clear[1] >= 0 and clear[2] < 0 and not plate.is_on():
			clear[2] = frame
		return ram.is_stunned() or ram.is_dead() or (clear[2] >= 0 and clear[1] >= 0)
	if not await _until(watch, 300):
		check(false, "relay: ride down the lane %s (%s, gate %.0f)" % [_where(), ram.state_name(), gate.length_px()])
		return result
	if clear[1] < 0:
		check(false, "relay: the ram stops before the gate %s (%s, gate %.0f)" % [_where(), ram.state_name(), gate.length_px()])
		return result
	result["early"] = clear[1] - clear[0]
	if clear[2] < 0:
		await _until(func() -> bool: return not plate.is_on(), 300)
		clear[2] = Engine.get_physics_frames()
	result["late"] = clear[2] + 12 - clear[1]
	if not await _until(func() -> bool: return ram.is_stunned() or ram.is_dead(), 200):
		check(false, "relay: the ride ends at the sill %s (%s)" % [_where(), ram.state_name()])
		return result
	if not check(ram.is_stunned(), "relay: the ram crashes into the sill (%s)" % ram.state_name()):
		return result
	_hold(1)
	if not await _until_landed(42, 200.0, 205.0, 120):
		check(false, "relay: step onto the sill %s" % _where())
		return result
	result["done"] = true
	return result


func _arm_the_exit() -> Array:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)
	var reached := [false]
	exit.body_entered.connect(func(body: Node2D) -> void: reached[0] = reached[0] or body == player())
	return reached


func _bomber() -> Assasin:
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Assasin and not enemy.is_queued_for_deletion():
			return enemy
	return null


func _target(channel: String) -> SwitchTarget:
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if node is SwitchTarget and node.channel == channel and level.is_ancestor_of(node):
			return node
	return null


## R7: show yourself to the bomber, back into the corner over the bricked target, then race the fuse to the far door.
func _play_fuse() -> Dictionary:
	var result := {"done": false, "margin": -1}
	var bomber := _bomber()
	var target := _target("fuse")
	var door := _gate("fuse")
	if not await _run_and_jump_at(206.0):
		return result
	if not await _until_landed(42, 208.0, 214.0, 90):
		check(false, "fuse: over the pillar %s" % _where())
		return result
	if not await _run_to(212.5, 1, 120):
		return result
	if not await _until(func() -> bool: return bomber._player_visible, 120):
		check(false, "fuse: the bomber sees the player %s" % _where())
		return result
	if not await _settle_at(208.6):
		check(false, "fuse: back against the pillar %s" % _where())
		return result
	if not await _until(func() -> bool: return target.is_on() or deaths > 0, 600):
		check(false, "fuse: the blast trips the bricked target (bomber %s)" % ("gone" if not is_instance_valid(bomber) else str((bomber.global_position / T).snapped(Vector2(0.1, 0.1)))))
		return result
	await _until(func() -> bool: return not player()._is_in_knockback and player().is_on_floor(), 60)
	if not check(_cell().x > 207.5, "fuse: the blast leaves the player behind the pillar %s" % _where()):
		return result
	if not await _run_and_jump_at(212.8):
		return result
	if not await _until_landed(42, 218.0, 228.0, 90):
		check(false, "fuse: over the first pit %s" % _where())
		return result
	if not await _run_and_jump_at(226.6):
		return result
	if not await _until_landed(42, 232.0, 241.0, 90):
		check(false, "fuse: over the second pit %s" % _where())
		return result
	if not await _run_to(242.5, 1, 120):
		check(false, "fuse: through the timed door %s (gap %.0f)" % [_where(), _gate_gap(door)])
		return result
	await _stop()
	result["margin"] = await _door_margin(door, 400)
	result["done"] = true
	return result


## Runs toward `direction`, jumps past `takeoff_x` and holds on until landing on `row` between `min_x` and `max_x`.
func _leap(direction: int, takeoff_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await _run_and_jump_at(takeoff_x, direction, 120):
		return false
	_hold(direction)
	var landed := await _until_landed(row, min_x, max_x, 90)
	_hold(0)
	return landed


## Keeps the smallest gap in pixels between the player and a deadly echo.
func _watch_echo_gap() -> void:
	var director: EchoDirector = level.get_meta(EchoDirector.META) if level.has_meta(EchoDirector.META) else null
	if director == null:
		return
	var body: Rect2 = director._player_rect()
	for echo in director.echoes():
		if echo.is_deadly():
			var kill := echo.kill_rect()
			var dx := maxf(0.0, maxf(kill.position.x - body.end.x, body.position.x - kill.end.x))
			var dy := maxf(0.0, maxf(kill.position.y - body.end.y, body.position.y - kill.end.y))
			echo_gap = minf(echo_gap, Vector2(dx, dy).length())


## The zigzag of ledges up the shaft from R7's door to the pen's entry ledge.
func _climb_the_shaft() -> bool:
	var hops := [[1, 244.3, 39, 246.0, 248.0], [-1, 246.2, 36, 242.0, 244.5], [1, 243.8, 33, 246.0, 248.0],
			[-1, 246.2, 30, 242.0, 244.5], [1, 243.8, 27, 246.0, 248.0], [-1, 246.2, 26, 232.0, 241.0]]
	for hop: Array in hops:
		if not await _leap(hop[0], hop[1], hop[2], hop[3], hop[4]):
			return check(false, "shaft: onto the ledge at row %d %s" % [hop[2], _where()])
	return true


## The zigzag of ledges from the last door to the surface, with the echo one second behind.
func _climb_to_the_surface() -> bool:
	var hops := [[-1, 200.5, 23, 196.0, 199.0], [1, 198.3, 20, 202.0, 205.0], [-1, 202.2, 17, 196.0, 199.0],
			[1, 198.3, 14, 202.0, 205.0], [-1, 202.2, 11, 196.0, 199.0], [1, 198.3, 8, 202.0, 215.0]]
	for hop: Array in hops:
		if not await _leap(hop[0], hop[1], hop[2], hop[3], hop[4]):
			return check(false, "surface: onto the ledge at row %d %s" % [hop[2], _where()])
	return true


## R8 pen: drop in, jump the ram's charge into the far wall, wait by the block for the second charge,
## climb the dazed ram onto the block and leave through the door its empty plate opens.
func _play_pen() -> Dictionary:
	var result := {"done": false, "stun_slack": -1}
	var ram := _ram_near(Vector2(222, 30))
	var door := _gate("sun")
	if not await _settle_at(231.95):
		check(false, "pen: walk to the end of the entry ledge %s" % _where())
		return result
	if not await _inch(func() -> bool: return not player().is_on_floor(), 160, -1):
		check(false, "pen: step off the entry ledge %s" % _where())
		return result
	if not await _until_landed(31, 230.0, 232.5, 90):
		check(false, "pen: drop to the floor %s" % _where())
		return result
	if not await _jump_the_charge(ram):
		return result
	if not await _until(func() -> bool: return ram.is_stunned(), 120):
		check(false, "pen: the ram crashes into the far wall (%s)" % ram.state_name())
		return result
	if not await _until_landed(31, 220.0, 241.0, 90):
		check(false, "pen: land after the first charge %s" % _where())
		return result
	if not await _settle_at(214.5, 300):
		check(false, "pen: wait by the block %s" % _where())
		return result
	if not await _jump_the_charge(ram, 100.0, 600):
		return result
	if not await _until(func() -> bool: return ram.is_stunned(), 120):
		check(false, "pen: the ram dazes itself on the block (%s)" % ram.state_name())
		return result
	var crashed_at := Engine.get_physics_frames()
	if not await _until_landed(31, 211.0, 220.0, 90):
		check(false, "pen: land behind the dazed ram %s" % _where())
		return result
	if not await _climb_the_ram(ram, -1, 26, 206.0, 210.0):
		check(false, "pen: climb the dazed ram onto the block %s" % _where())
		return result
	result["stun_slack"] = crashed_at + ram.stun_ticks() + 27 - Engine.get_physics_frames()
	if not check(_gate_gap(door) >= 32.0, "pen: the door is open while the ram is off its plate (gap %.0f)" % _gate_gap(door)):
		return result
	result["done"] = true
	return result


## Plays from checkpoint `index` (0 is the level start) to the next one.
func _play_segment(index: int) -> bool:
	match index:
		0:
			return await _play_step()
		1:
			return (await _play_weigh())["done"]
		2:
			return await _play_ferry()
		3:
			return (await _play_shrine())["done"]
		4:
			return (await _play_pair())["done"]
		5:
			return (await _play_relay())["done"]
		6:
			return (await _play_fuse())["done"]
		7:
			return await _climb_the_shaft()
		8:
			return (await _play_pen())["done"] and await _climb_to_the_surface()
	return false


## Everything a death must put back: rams, gates, plates, targets, the bomber, cracked blocks and echoes.
func _state() -> Dictionary:
	var found := {}
	for ram: Ram in _rams():
		found["ram %s" % (ram.home / T).round()] = "%s %s" % [(ram.global_position / 4.0).round(), ram.state_name()]
	for node in get_tree().get_nodes_in_group("switch_driven"):
		if node is SwitchBarrier and level.is_ancestor_of(node):
			found["gate %s" % node.channel] = node.length_px()
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if level.is_ancestor_of(node):
			found["%s %s %s" % [node.get_class(), node.channel, (node.global_position / T).floor()]] = node.is_on()
	found["bombers"] = level.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Assasin and not n.is_queued_for_deletion()).size()
	found["cracked blocks"] = level.get_node("Blocks").get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	var director: EchoDirector = level.get_meta(EchoDirector.META) if level.has_meta(EchoDirector.META) else null
	found["echoes"] = director.echoes().size() if director != null else 0
	for shrine: EchoShrine in get_tree().get_nodes_in_group(&"echo_shrines"):
		found["shrine %s" % shrine.tag] = shrine.phase
	return found


func _same_state(before: Dictionary, after: Dictionary, label: String) -> bool:
	var same := true
	for key: String in before:
		if not after.has(key) or str(after[key]) != str(before[key]):
			same = check(false, "%s: %s is %s again after a death (got %s)" % [label, key, before[key], after.get(key, "nothing")]) and same
	for key: String in after:
		if not before.has(key):
			same = check(false, "%s: %s appears after a death" % [label, key]) and same
	return same


func _start_frame_cost() -> void:
	physics_started = Time.get_ticks_usec()


## The time from the start of a physics tick to the next process frame: every node's physics step and the physics server's.
func _sample_frame_cost() -> void:
	if physics_started < 0:
		return
	var cost := float(Time.get_ticks_usec() - physics_started)
	physics_started = -1
	if not frame_costs.has(room):
		frame_costs[room] = []
	frame_costs[room].append(cost)


func test_r1_step_the_dazed_ram_is_a_step() -> void:
	await _begin()
	var started := Engine.get_physics_frames()
	check(await _play_step(), "the step room is played through %s" % _where())
	check(deaths == 0, "no deaths in the step room (%d)" % deaths)
	metric("r1_step_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r1_stun_slack_ticks", step_slack)
	await _finish()


func test_r2_weigh_in_the_ram_holds_the_door() -> void:
	await _begin()
	await _respawn_at(1)
	var started := Engine.get_physics_frames()
	var result := await _play_weigh()
	check(result["done"], "the weigh-in is played through %s" % _where())
	check(deaths == 0, "no deaths in the weigh-in (%d)" % deaths)
	metric("r2_weigh_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r2_door_margin_ticks", result["margin"])
	await _finish()


func test_r3_ferry_ride_under_the_crushers() -> void:
	await _begin()
	await _respawn_at(2)
	var started := Engine.get_physics_frames()
	check(await _play_ferry(), "the ferry is played through %s" % _where())
	check(deaths == 0, "no deaths on the ferry (%d)" % deaths)
	metric("r3_ferry_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r3_crusher_margin_ticks", ferry_margin)
	await _finish()


func test_r4_shrine_the_echo_holds_the_door() -> void:
	await _begin()
	await _respawn_at(3)
	var started := Engine.get_physics_frames()
	var result := await _play_shrine()
	check(result["done"], "the shrine is played through %s" % _where())
	check(deaths == 0, "no deaths at the shrine (%d)" % deaths)
	metric("r4_shrine_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r4_door_margin_ticks", result["margin"])
	await _finish()


func test_r5_two_at_once_the_echo_is_the_second_pair_of_feet() -> void:
	await _begin()
	await _respawn_at(4)
	var started := Engine.get_physics_frames()
	var result := await _play_pair()
	check(result["done"], "two at once is played through %s" % _where())
	check(deaths == 0, "no deaths in two at once (%d)" % deaths)
	metric("r5_pair_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r5_door_margin_ticks", result["margin"])
	await _finish()


func test_r6_relay_ride_through_the_gate_your_echo_holds() -> void:
	await _begin()
	await _respawn_at(5)
	var started := Engine.get_physics_frames()
	var result := await _play_relay()
	check(result["done"], "the relay is played through %s" % _where())
	check(deaths == 0, "no deaths in the relay (%d)" % deaths)
	metric("r6_relay_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r6_gate_early_ticks", result["early"])
	metric("r6_gate_late_ticks", result["late"])
	await _finish()


func test_r7_fuse_the_bomber_opens_the_target() -> void:
	await _begin()
	await _respawn_at(6)
	var started := Engine.get_physics_frames()
	var result := await _play_fuse()
	check(result["done"], "the fuse is played through %s" % _where())
	check(deaths == 0, "no deaths in the fuse (%d)" % deaths)
	metric("r7_fuse_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r7_door_margin_ticks", result["margin"])
	await _finish()


func test_r8_surface_get_the_ram_off_the_switch_and_climb_out() -> void:
	await _begin()
	await _respawn_at(7)
	var reached := _arm_the_exit()
	var started := Engine.get_physics_frames()
	check(await _climb_the_shaft(), "the shaft is climbed %s" % _where())
	var pen := await _play_pen()
	check(pen["done"], "the pen is played through %s" % _where())
	echo_gap = INF
	get_tree().physics_frame.connect(_watch_echo_gap)
	check(await _climb_to_the_surface(), "the climb out is made ahead of the echo %s" % _where())
	_hold(1)
	check(await _until(func() -> bool: return reached[0], 200), "the exit is reached %s" % _where())
	get_tree().physics_frame.disconnect(_watch_echo_gap)
	check(is_finite(echo_gap), "the echo was live behind the player on the climb")
	check(deaths == 0, "no deaths on the way out (%d)" % deaths)
	metric("r8_surface_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	metric("r8_stun_slack_ticks", pen["stun_slack"])
	metric("r8_echo_gap_px", snappedf(echo_gap, 0.1))
	await _finish()


func test_structure() -> void:
	await _begin()
	check(level is LevelManager, "the root is a LevelManager")
	check(level.level_name == "Level 07", "level name (got '%s')" % level.level_name)
	check(level.next_level_path == "res://levels/level08/Level08.tscn", "Level 7 leads to %s" % level.next_level_path)
	var exit: Node = level.get_node_or_null("LevelDoneArea")
	check(exit != null and not exit.is_final_level, "its exit leads on")
	check(level.get_node("Checkpoints").get_child_count() == CHECKPOINT_CELLS.size(), "%d checkpoints" % CHECKPOINT_CELLS.size())
	for i in CHECKPOINT_CELLS.size():
		check(_checkpoints()[i].global_position.distance_to(CHECKPOINT_CELLS[i] * T) < 12.0, "checkpoint %d is where the route expects it" % (i + 1))
	var background: Node = level.get_node("Background")
	check(background.scenery == 1, "a cave lies behind the level")
	check(background.zone_scenery == 0 and background.zone_rect.has_area(), "a window of sky lies over the exit")
	check(background.zone_rect.has_point(exit.global_position + Vector2(0.0, -4.0 * T)), "the sky window opens just above the exit")
	check(not background.zone_rect.has_point(_checkpoints()[7].global_position), "the pen below the surface keeps the cave")
	check(_rams().size() == 5, "five rams (%d)" % _rams().size())
	check(get_tree().get_nodes_in_group(&"echo_shrines").size() == 4, "four echo shrines")
	check(_bomber() != null, "one bomber")
	check(_target("fuse") != null and _target("fuse").mode == 2, "a timed target")
	check(_gate("pair").logic == 1, "the two-plate door needs both plates")
	check(_gate("sun").invert, "the last door opens when its plate is empty")
	await _finish()


func test_every_checkpoint_is_a_safe_respawn() -> void:
	await _begin()
	for i in range(1, CHECKPOINT_CELLS.size() + 1):
		await _respawn_at(i)
		var spot := player().global_position
		await physics_frames(_ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [i, deaths])
		check(player().global_position.distance_to(spot) < 8.0, "nothing moves the player off checkpoint %d" % i)
	await _finish()


func test_every_room_is_put_back_by_a_death_and_plays_again() -> void:
	await _begin()
	for i in range(1, CHECKPOINT_CELLS.size() + 1):
		await _respawn_at(i)
		var next: Node2D = _checkpoints()[i] if i < CHECKPOINT_CELLS.size() else null
		if next != null:
			next._is_active = true
		var before := _state()
		if not check(await _play_segment(i), "checkpoint %d: the room is played %s" % [i, _where()]):
			break
		await _respawn_at(i)
		_same_state(before, _state(), "checkpoint %d" % i)
		check(await _play_segment(i), "checkpoint %d: the room plays again after a death %s" % [i, _where()])
		check(deaths == 0, "checkpoint %d: no deaths (%d)" % [i, deaths])
		await _respawn_at(i)
		if next != null:
			next._is_active = false
	await _finish()


func test_softlock_a_wasted_bomb_is_undone_by_the_spikes() -> void:
	await _begin()
	await _respawn_at(6)
	var target := _target("fuse")
	await _run_and_jump_at(206.0)
	await _until_landed(42, 208.0, 214.0, 90)
	await _settle_at(213.7)
	check(await _until(func() -> bool: return _bomber() == null, 400), "the bomber blows up beside the player, away from the target")
	check(not target.is_on() and _gate_gap(_gate("fuse")) < 1.0, "the wasted blast leaves the timed door shut")
	await _until(func() -> bool: return player().is_on_floor() and not player()._is_in_knockback, 120)
	await _run_and_jump_at(206.0, 1, 120)
	_hold(1)
	await _until(func() -> bool: return false, 200)
	check(deaths == 1, "the spikes in the first pit are a way to start the room again %s" % _where())
	await _wait_alive()
	deaths = 0
	check(_bomber() != null and not target.is_on(), "the bomber and the bricked target are back")
	check(level._current_checkpoint == _checkpoints()[5].get_path(), "the respawn is at the fuse checkpoint")
	check((await _play_fuse())["done"], "the fuse is played after the reset %s" % _where())
	await _finish()


func test_softlock_a_missed_daze_in_the_pen_comes_round_again() -> void:
	await _begin()
	await _respawn_at(8)
	var ram := _ram_near(Vector2(222, 30))
	var door := _gate("sun")
	await _settle_at(231.95)
	await _inch(func() -> bool: return not player().is_on_floor(), 160, -1)
	await _until_landed(31, 230.0, 232.5, 90)
	check(await _jump_the_charge(ram), "the first charge is jumped")
	check(await _until(func() -> bool: return ram.is_stunned(), 120), "the ram dazes itself on the far wall")
	await _until_landed(31, 220.0, 241.0, 90)
	await _settle_at(214.5, 300)
	check(await _jump_the_charge(ram, 100.0, 600), "the charge toward the block is jumped")
	check(await _until(func() -> bool: return ram.is_stunned(), 120), "the ram dazes itself on the block")
	await _until_landed(31, 211.0, 220.0, 90)
	await _settle_at(224.5, 300)
	check(await _until(func() -> bool: return ram.state_name() == &"WINDUP", 400), "left alone, the ram wakes and goes for the player again (%s)" % ram.state_name())
	check(await _jump_the_charge(ram, 100.0, 120), "its charge away from the block is jumped")
	check(await _until(func() -> bool: return ram.is_stunned(), 200), "it dazes itself on the far wall again")
	await _until_landed(31, 211.0, 241.0, 90)
	await _settle_at(214.5, 300)
	check(await _jump_the_charge(ram, 100.0, 900), "it comes back and charges toward the block again")
	check(await _until(func() -> bool: return ram.is_stunned(), 120), "it dazes itself on the block again")
	await _until_landed(31, 211.0, 220.0, 90)
	check(await _climb_the_ram(ram, -1, 26, 206.0, 210.0), "this time the dazed ram is climbed onto the block")
	check(_gate_gap(door) >= 32.0, "the door is open (gap %.0f)" % _gate_gap(door))
	check(deaths == 0, "no deaths (%d)" % deaths)
	await _finish()


func test_softlock_a_rider_stranded_at_the_closed_relay_gate_is_caught_by_the_echo() -> void:
	await _begin()
	await _respawn_at(5)
	var ram := _ram_near(Vector2(166, 43))
	await _run_to(159.3)
	_hold(0)
	check(await _until_landed(44, 159.0, 165.0, 90), "into the hall %s" % _where())
	await _settle_at(164.5)
	await physics_frames(_ticks(0.3))
	check(await _hop_onto(ram, 32.0), "onto the ram %s" % _where())
	await _stop(4)
	check(await _provoke_and_ride(ram), "the ram charges with the rider")
	check(await _until(func() -> bool: return ram.is_stunned(), 200), "the ram crashes into the shut gate")
	check(ram.global_position.x < 190.0 * T, "the ram stops in front of the gate %s" % (ram.global_position / T).snapped(Vector2(0.1, 0.1)))
	check(await _until(func() -> bool: return false, 600) == false and deaths == 1, "the echo catches the stranded rider")
	await _wait_alive()
	deaths = 0
	check(level._current_checkpoint == _checkpoints()[4].get_path(), "the respawn is at the relay checkpoint")
	var home_ram := _ram_near(Vector2(166, 43))
	check(home_ram.state_name() == &"IDLE" and home_ram.global_position.distance_to(home_ram.home) < 4.0, "the ram is back at home")
	check((await _play_relay())["done"], "the relay is played after the reset %s" % _where())
	await _finish()


## Each room five times, idling up to 97 ticks (most of a crusher beat) after the respawn first, so moving things meet the player at other phases.
func test_every_room_plays_from_a_late_start() -> void:
	var names := ["step", "weigh-in", "ferry", "shrine", "two at once", "relay", "fuse", "shaft", "pen and climb out"]
	var offsets := [0, 17, 41, 67, 97]
	var least := ""
	var least_passed := offsets.size() + 1
	for i in names.size():
		var passed := 0
		for run in offsets.size():
			if i == 0 or run == 0:
				await _begin()
				_arm_the_exit()
			if i > 0:
				await _respawn_at(i)
			if i < CHECKPOINT_CELLS.size():
				_checkpoints()[i]._is_active = true
			await physics_frames(offsets[run])
			var played := await _play_segment(i)
			if check(played and deaths == 0, "%s after %d idle ticks %s" % [names[i], offsets[run], _where()]):
				passed += 1
			await release_inputs()
		metric("late_start_%s" % names[i].replace(" ", "_"), "%d/%d" % [passed, offsets.size()])
		if passed < least_passed:
			least_passed = passed
			least = names[i]
	metric("least_reliable_room", "%s %d/%d" % ["every room" if least_passed == offsets.size() else least, least_passed, offsets.size()])
	await _finish()


func test_launcher_opens_level_7_without_recording_times() -> void:
	var launcher: Node = load(LAUNCHER).instantiate()
	get_tree().root.add_child(launcher)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == LEVEL, "the launcher opens Level 7 (got %s)" % get_tree().current_scene.scene_file_path)
	check(LeaderboardManager.was_skipped(), "a run started from the launcher records no times")
	await physics_frames(30)
	launcher.queue_free()
	LeaderboardManager.clear_skip_detection()


func test_full_run() -> void:
	await _begin()
	var reached := _arm_the_exit()
	frame_costs.clear()
	get_tree().physics_frame.connect(_start_frame_cost)
	get_tree().process_frame.connect(_sample_frame_cost)
	var started := Engine.get_physics_frames()
	var names := ["step", "weigh-in", "ferry", "shrine", "two at once", "relay", "fuse", "shaft", "pen and climb out"]
	var done := true
	for i in names.size():
		room = i
		done = done and check(await _play_segment(i), "full run: %s %s" % [names[i], _where()])
	_hold(1)
	done = done and check(await _until(func() -> bool: return reached[0], 200), "full run: into the exit")
	get_tree().physics_frame.disconnect(_start_frame_cost)
	get_tree().process_frame.disconnect(_sample_frame_cost)
	check(deaths == 0, "full run without a death (%d)" % deaths)
	check(level._current_checkpoint == _checkpoints()[-1].get_path(), "the run took the last checkpoint on the way")
	metric("full_run_seconds", snappedf(_seconds(Engine.get_physics_frames() - started), 0.01))
	var busiest := -1
	var busiest_mean := 0.0
	var worst := 0.0
	var worst_room := -1
	for key: int in frame_costs:
		var costs: Array = frame_costs[key]
		var mean: float = costs.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(costs.size(), 1)
		if costs.max() > worst:
			worst = costs.max()
			worst_room = key
		if mean > busiest_mean:
			busiest_mean = mean
			busiest = key
	metric("busiest_room", names[busiest] if busiest >= 0 else "none")
	metric("busiest_room_mean_physics_usec", roundi(busiest_mean))
	metric("worst_physics_frame_usec", roundi(worst))
	metric("worst_physics_frame_room", names[worst_room] if worst_room >= 0 else "none")
	await _finish()
