class_name LevelRoute
extends RoutePlayer
## A level played as legs from checkpoint to checkpoint, each leg retried from its checkpoint the way a player retries.

const DIR := "res://tests/routes"
const SPAWN := Vector2.INF

var level_path := ""
var rng_seed := 1
var retry_limit := 3
var retries := 0
var total_deaths := 0
var entered_at := 0
var _leg := 0
var _legs: Array[Leg] = []
var _taken: Array[Checkpoint] = []
var _taken_legs: Array[int] = []


class Leg:
	var name: String
	var play: Callable
	var from: Vector2
	var recover: Callable

	func _init(leg_name: String, leg_play: Callable, from_cell: Vector2, leg_recover: Callable) -> void:
		name = leg_name
		play = leg_play
		from = from_cell
		recover = leg_recover


static func path_for(level_scene: String) -> String:
	return DIR.path_join(level_scene.get_file().get_basename().to_lower() + "_route.gd")


static func for_level(level_scene: String) -> LevelRoute:
	var path := path_for(level_scene)
	return load(path).new() if ResourceLoader.exists(path) else null


func _init(scene := "") -> void:
	level_path = scene


## `from` is the cell of the flag the leg starts at, `recover` gets a stranded but living player back to it
func leg(leg_name: String, play_leg_once: Callable, from := SPAWN, recover := Callable()) -> void:
	_legs.append(Leg.new(leg_name, play_leg_once, from, recover))


func leg_count() -> int:
	return _legs.size()


func leg_name(index: int) -> String:
	return _legs[index].name


func leg_from(index: int) -> Vector2:
	return _legs[index].from


## loads the level as a fresh ranked run
func begin() -> void:
	await release_inputs()
	await enter(await load_level(level_path))


## takes over a level that is already loaded, as the run arrived in it
func enter(loaded: Node) -> void:
	level = loaded
	deaths = 0
	_taken.clear()
	_taken_legs.clear()
	entered_at = Engine.get_physics_frames()
	if not player().player_death.is_connected(_on_death):
		player().player_death.connect(_on_death)
	for checkpoint in checkpoints():
		if not checkpoint.checkpoint_activated.is_connected(_on_taken):
			checkpoint.checkpoint_activated.connect(_on_taken)
	await wait_for_the_enemies()


func checkpoints() -> Array[Checkpoint]:
	var found: Array[Checkpoint] = []
	for node in get_tree().get_nodes_in_group("checkpoints"):
		if level.is_ancestor_of(node):
			found.append(node)
	return found


func checkpoint_at(flag_cell: Vector2) -> Checkpoint:
	var best: Checkpoint = null
	for checkpoint in checkpoints():
		if best == null or checkpoint.global_position.distance_to(flag_cell * T) < best.global_position.distance_to(flag_cell * T):
			best = checkpoint
	return best


## null for the leg that starts at the spawn
func start_of(index: int) -> Checkpoint:
	return null if _legs[index].from == SPAWN else checkpoint_at(_legs[index].from)


## legs whose checkpoint was taken, in the order they were taken
func taken_legs() -> Array[int]:
	return _taken_legs


func took_every_checkpoint_in_order() -> bool:
	return _taken_legs == Array(range(1, _legs.size()), TYPE_INT, "", null)


## every leg in turn from where the player stands, true once the exit has taken them to the next scene
func play() -> bool:
	for index in _legs.size():
		if not await play_leg(index):
			return false
	return true


func play_leg(index: int) -> bool:
	for tries in retry_limit + 1:
		if await attempt(index, tries):
			return true
		if tries == retry_limit or not await _back_to_the_start(index):
			break
		retries += 1
	return false


## one try at the leg, cleared once its end checkpoint is taken or the exit reached
func attempt(index: int, tries := 0) -> bool:
	seed(hash([rng_seed, index, tries]))
	_leg = index
	deaths = 0
	failure = ""
	var finished: bool = await _legs[index].play.call()
	var cleared := _cleared(index)
	if not cleared and failure == "":
		failure = "died" if deaths > 0 else ("stopped short of the next checkpoint" if finished else "gave up")
	if not cleared:
		print("ROUTE %s %s, try %d: %s" % [level_path.get_file().get_basename(), _legs[index].name, tries + 1, failure])
	if cleared and index == _legs.size() - 1:
		await release_inputs()
		await SceneChanger.scene_loaded
	return cleared


## test setup, not a move: takes the leg's checkpoint by standing the player on it and dies there, so the leg starts like a retry
func respawn_at(index: int) -> void:
	await release_inputs()
	var checkpoint := start_of(index)
	if checkpoint == null:
		await begin()
		return
	if checkpoint in _taken and not checkpoint.is_latest():
		await begin()
		checkpoint = start_of(index)
	for i in 120 if not checkpoint.is_latest() else 0:
		player().teleport(checkpoint.global_position)
		player().velocity = Vector2.ZERO
		await physics_frames(1)
		if checkpoint.is_latest():
			break
	player().die()
	await wait_for_the_respawn()
	await until(func() -> bool: return player().is_on_floor(), 60)


func wait_for_the_enemies() -> void:
	var manager := level.get_node_or_null("Pathfinder") as PathfinderManager
	if manager == null:
		return
	for i in 3600:
		var waiting := get_tree().get_nodes_in_group("Enemies").any(func(enemy: Node) -> bool:
			return enemy is Enemy and not manager.is_ready_for(enemy))
		if not waiting:
			return
		await get_tree().physics_frame


## the checkpoint the current leg runs to, or for the last leg the exit
func next_checkpoint_taken() -> bool:
	return _cleared(_leg)


func until_taken(max_frames := 60) -> bool:
	return await until(next_checkpoint_taken, max_frames) or fail("missed the next checkpoint")


func run_on_to_the_checkpoint(direction: int, max_frames := 240) -> bool:
	hold(direction)
	return await until_taken(max_frames)


## walks over to the flag the leg ends at and stops once it is taken
func walk_to_the_checkpoint(max_frames := 240) -> bool:
	var flag := start_of(_leg + 1)
	var walk := func() -> bool:
		hold(signi(roundi(flag.global_position.x - player().global_position.x)))
		return next_checkpoint_taken()
	var reached := await until(walk, max_frames)
	await stop()
	return reached or fail("missed the next checkpoint")


## runs on to a cell and stops there
func walk_on_to(cell_x: float) -> bool:
	var reached := await run_to(cell_x, 1, 240)
	await stop()
	return reached


## stands still until the level has run `frames` ticks since the route took it over
func wait_at_the_start(frames: int) -> void:
	hold(0)
	while Engine.get_physics_frames() - entered_at < frames:
		await step()


func seconds(frames: int) -> float:
	return snappedf(float(frames) / Engine.physics_ticks_per_second, 0.01)


## the exit saves a best-run ghost, tests leave none behind
func forget_ghost() -> void:
	DirAccess.remove_absolute(GhostRun.path_for_level(level_path))


## test only: plays every leg from where the player stands and checks the run
func check_play() -> void:
	var started := Engine.get_physics_frames()
	check(await play(), "the route clears the level: %s" % failure)
	check(took_every_checkpoint_in_order(), "the route takes every checkpoint in order %s" % [taken_legs()])
	metric("clear_seconds", seconds(Engine.get_physics_frames() - started))
	metric("retries", retries)
	metric("deaths", total_deaths)
	forget_ghost()


## test only: one try at leg `index` from a respawn at its checkpoint, the way the guide recorder plays it
func check_leg_alone(index: int) -> void:
	await begin()
	if index > 0:
		await respawn_at(index)
	var started := Engine.get_physics_frames()
	check(await attempt(index), "%s is played through: %s" % [leg_name(index), failure])
	check(deaths == 0, "no deaths in %s (%d)" % [leg_name(index), deaths])
	metric("%s_seconds" % leg_name(index).replace(" ", "_"), seconds(Engine.get_physics_frames() - started))
	forget_ghost()


func _cleared(index: int) -> bool:
	if index == _legs.size() - 1:
		return level.is_completed()
	return start_of(index + 1) in _taken


func _back_to_the_start(index: int) -> bool:
	await release_inputs()
	if deaths == 0:
		if not _legs[index].recover.is_valid() or not await _legs[index].recover.call():
			print("ROUTE %s %s: stranded alive with no way back" % [level_path.get_file().get_basename(), _legs[index].name])
			return false
		await release_inputs()
		if deaths == 0:
			return true
	await wait_for_the_respawn()
	return true


func wait_for_the_respawn() -> void:
	for i in 600:
		await get_tree().physics_frame
		if not player().is_dead and player().is_physics_processing():
			break
	await physics_frames(2)
	await wait_for_the_enemies()
	deaths = 0


## the parked player can die below a level that is already done, the level ignores that and so do routes
func _on_death() -> void:
	if not is_instance_valid(level) or level.is_completed():
		return
	deaths += 1
	total_deaths += 1


func _on_taken(checkpoint: Checkpoint) -> void:
	_taken.append(checkpoint)
	for index in range(1, _legs.size()):
		if start_of(index) == checkpoint:
			_taken_legs.append(index)


## wall jumps up between two walls, turning away from each wall it touches
func wall_climb(top_reached: Callable, max_frames := 900) -> bool:
	press("move_up")
	for i in max_frames:
		await step()
		if interrupted():
			return false
		if top_reached.call():
			release("move_up")
			return true
		if player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			hold(0)
			await between_ticks()
			hold(normal)
			await wait(2)
	return fail("wall climb %s" % where())
