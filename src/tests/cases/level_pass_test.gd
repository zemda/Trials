extends TrialsTest

const T := 16.0

var level: LevelManager
var deaths := 0


func _count_death() -> void:
	deaths += 1


func begin(path: String) -> void:
	level = await load_level(path)
	deaths = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await graphs_ready()


func finish() -> void:
	await release_inputs()
	if player().player_death.is_connected(_count_death):
		player().player_death.disconnect(_count_death)


func graphs_ready() -> void:
	var manager: PathfinderManager = level.get_node_or_null("Pathfinder")
	if manager == null:
		return
	for i in 3600:
		var all_ready := true
		for enemy in get_tree().get_nodes_in_group("Enemies"):
			if enemy is Enemy and not manager.is_ready_for(enemy):
				all_ready = false
		if all_ready:
			return
		await get_tree().physics_frame


func ticks(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func cell() -> Vector2:
	return Vector2(player().global_position.x / T, (player().global_position.y + 3.0) / T)


func where() -> String:
	return "(%.1f, %.1f)" % [cell().x, cell().y]


func hold(direction: int) -> void:
	if direction > 0:
		release("move_left")
		press("move_right")
	elif direction < 0:
		release("move_right")
		press("move_left")
	else:
		release("move_left")
		release("move_right")


func jump() -> void:
	await between_ticks()
	press("move_up")
	for i in 6:
		await physics_frames(1)
		if player().velocity.y < 0.0:
			break


func until(done: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if done.call():
			return true
		await physics_frames(1)
		if player().velocity.y > 0.0:
			release("move_up")
		if deaths > 0:
			return false
	return done.call()


func run_to(cell_x: float, direction := 1, max_frames := 600) -> bool:
	hold(direction)
	return await until(func() -> bool: return (cell().x - cell_x) * direction >= 0.0, max_frames)


func run_and_jump_at(cell_x: float, direction := 1, max_frames := 600) -> bool:
	if not await run_to(cell_x, direction, max_frames):
		return false
	await jump()
	return deaths == 0


func stop(frames := 1) -> void:
	hold(0)
	await physics_frames(frames)


## Holds toward target_x and brakes with the weak air control so the jump comes down on it; cut releases the jump after that many ticks for a lower arc.
func steer_to(target_x: float) -> void:
	var dx := (target_x - cell().x) * T
	var vx := player().velocity.x
	var braking := vx * absf(vx) / (2.0 * 300.0)
	hold(1 if dx - braking > 2.0 else (-1 if dx - braking < -2.0 else 0))


func hop_to(target_x: float, max_frames := 160, cut := -1) -> bool:
	await jump()
	for i in max_frames:
		if i == cut:
			release("move_up")
		steer_to(target_x)
		await physics_frames(1)
		if player().velocity.y > 0.0:
			release("move_up")
		if deaths > 0:
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return true
	return false


## Walks to from_x, runs toward the target and jumps at jump_x.
func hop(from_x: float, jump_x: float, target_x: float, cut := -1) -> bool:
	var direction := 1 if target_x > jump_x else -1
	if absf(cell().x - from_x) > 0.15:
		hold(1 if from_x > cell().x else -1)
		await until(func() -> bool: return absf(cell().x - from_x) < 0.15, 90)
		await stop(4)
	await run_to(jump_x, direction, 90)
	return await hop_to(target_x, 160, cut)


func seconds_since(tick: int) -> float:
	return (Engine.get_physics_frames() - tick) / float(Engine.physics_ticks_per_second)


func landed_on(row: float, min_x := -INF, max_x := INF) -> bool:
	return player().is_on_floor() and absf(cell().y - row) < 0.25 and cell().x >= min_x and cell().x <= max_x


func until_landed(row: float, min_x := -INF, max_x := INF, max_frames := 400) -> bool:
	return await until(func() -> bool: return landed_on(row, min_x, max_x), max_frames)


func place(at: Vector2) -> void:
	await release_inputs()
	for i in 4:
		player().teleport(at)
		player().velocity = Vector2.ZERO
		await physics_frames(1)


func checkpoint_near(at: Vector2) -> Checkpoint:
	var best: Checkpoint = null
	for checkpoint: Checkpoint in level.get_node("Checkpoints").get_children():
		if best == null or checkpoint.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = checkpoint
	return best


func wait_alive() -> void:
	for i in 600:
		await get_tree().physics_frame
		if not player().is_dead and not level._is_recreating_nodes:
			break
	await physics_frames(2)


func die_and_respawn() -> void:
	await release_inputs()
	player().die()
	await wait_alive()
	await graphs_ready()
	deaths = 0


## A checkpoint is a fair respawn when it activates where a player passes and nothing hurts or moves a player waiting on it.
func check_checkpoint_respawn(checkpoint: Checkpoint, wait_seconds := 4.0) -> void:
	check(level._current_checkpoint == checkpoint.get_path(), "the checkpoint at %s is the current one" % (checkpoint.global_position / T).round())
	await die_and_respawn()
	check(player().global_position.distance_to(checkpoint.global_position) < 24.0, "the respawn is at the checkpoint (%s)" % where())
	await until(func() -> bool: return player().is_on_floor(), 60)
	var spot := player().global_position
	await physics_frames(ticks(wait_seconds))
	check(deaths == 0, "waiting %.0f s after the respawn is safe (%d deaths)" % [wait_seconds, deaths])
	check(player().is_on_floor() and player().global_position.distance_to(spot) < 8.0, "the player stands still on the checkpoint (%s)" % where())
