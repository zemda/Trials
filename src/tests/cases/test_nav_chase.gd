extends TrialsTest
## Enemy behaviours on top of navigation, with the real enemy scenes: chasing
## the real player to another platform, and a lurker finding its way back to a
## ceiling. The chase arena is built far above a loaded level (the player needs
## a level around it), out of reach of the level's own tiles and enemies.

const ASSASSIN_SCENE := "res://nodes/enemy/assassin/Assassin.tscn"
const SPITTER_SCENE := "res://nodes/enemy/spitter/Spitter.tscn"
const LURKER_SCENE := "res://nodes/enemy/lurker/lurker.tscn"
const LEVEL := "res://levels/level04/Level04.tscn"
## Has assassins, so its reset path recreates real enemies.
const RESET_LEVEL := "res://levels/level02/Level02.tscn"
const ARENA_ORIGIN := Vector2i(-400, -200)
const LURKER_ORIGIN := Vector2i(-20, -10)
const S := "S"
const P := "P"
const TIMEOUT_SECONDS := 15.0

## The player waits beyond a gap, on a two cell step. Both are in plain sight
## from the start, about 300 px away (enemies notice the player within 320 px).
const CHASE := [
	"................................",
	"...................P............",
	"..................##############",
	"S.................##############",
	"########.....###################",
]
## A ceiling over a raised floor across a gap; open sky over the start.
const CEILING := [
	"............########",
	"............L.......",
	"....................",
	"....................",
	"....................",
	"S..........#########",
	"######.....#########",
]


func test_assassin_reaches_the_player_and_explodes() -> void:
	var arena := await _chase_arena()
	if arena == null:
		return
	var enemy := arena.spawn(ASSASSIN_SCENE, arena.cell(S))
	(enemy as Assasin).should_wander = false
	var seconds := await _wait_for(enemy, func() -> bool: return enemy.fsm.current_state.name == "state_explode")
	check(seconds >= 0.0, "the assassin did not reach the player in %.0f s (%s)" % [
			TIMEOUT_SECONDS, _describe(arena, enemy)])
	metric("assassin_seconds_to_explode", snappedf(seconds, 0.01))
	await _finish(arena)


func test_spitter_closes_in_across_the_gap() -> void:
	var arena := await _chase_arena()
	if arena == null:
		return
	var enemy := arena.spawn(SPITTER_SCENE, arena.cell(S))
	enemy._projectile_scene = null # its shots would kill the player and reset the level
	var state: EnemyMove = enemy.fsm.get_node("state_chasing")
	var player := player()
	# Within its chasing threshold of the player, standing past the gap.
	var seconds := await _wait_for(enemy, func() -> bool:
		return enemy.is_on_floor() and _cell(arena, enemy).x >= arena.cell(S).x + 13 \
				and enemy.global_position.distance_to(player.global_position) <= state.chasing_threshold)
	check(seconds >= 0.0, "the spitter did not get within %.0f px of the player in %.0f s (%s)" % [
			state.chasing_threshold, TIMEOUT_SECONDS, _describe(arena, enemy)])
	metric("spitter_seconds_to_close_in", snappedf(seconds, 0.01))
	await _finish(arena)


func test_lurker_returns_to_a_ceiling() -> void:
	var arena := NavArena.create(self, CEILING, LURKER_ORIGIN)
	var enemy := arena.spawn(LURKER_SCENE, arena.cell(S))
	(enemy as LurkingEnemy)._original_ceiling_position = arena.center(arena.cell("L"))
	await physics_frames(2)
	enemy.fsm.change_state_to(enemy.fsm.states["RETURNING_TO_CEILING"])
	var below_ceiling := arena.center(LURKER_ORIGIN + Vector2i(0, 2)).y
	var seconds := await _wait_for(enemy, func() -> bool:
		return enemy.fsm.current_state.name == "state_lurking" and enemy.global_position.y < below_ceiling)
	check(seconds >= 0.0, "the lurker did not get back onto a ceiling in %.0f s (%s)" % [
			TIMEOUT_SECONDS, _describe(arena, enemy)])
	arena.queue_free()
	await physics_frames(1)


func test_level_reset_keeps_navigation_working() -> void:
	# A player death makes the level free and recreate its enemies; they must be
	# registered again and plan on the graph built before (no rebuild per death).
	var level := await load_level(RESET_LEVEL)
	var manager: PathfinderManager = level.get_node("Pathfinder")
	var before := get_tree().get_nodes_in_group("Enemies")
	if not check(not before.is_empty(), "the level should have enemies"):
		return
	var frames := 0
	while not manager.is_ready_for(before[0]) and frames < 600:
		await get_tree().physics_frame
		frames += 1
	if not check(manager.is_ready_for(before[0]), "graph not ready after %d frames" % frames):
		return
	var graphs := manager.get_pathfinder().graphs()

	level._on_player_death()
	frames = 0
	while (level._is_recreating_nodes or _any_valid(before)) and frames < 300:
		await get_tree().physics_frame
		frames += 1
	await physics_frames(2)

	var after := get_tree().get_nodes_in_group("Enemies")
	check(after.size() == before.size(), "%d enemies after the reset, %d before" % [after.size(), before.size()])
	check(manager.get_pathfinder().graphs() == graphs, "the reset should keep the built graphs")
	var planned := 0
	for enemy: Enemy in after:
		check(enemy._path_finder == manager.get_pathfinder(), "%s is not registered after the reset" % enemy.name)
		check(manager.is_ready_for(enemy), "%s has no graph after the reset" % enemy.name)
		var route := manager.get_pathfinder().find_route(enemy.get_movement_profile(), enemy.global_position,
				enemy.global_position + Vector2(48.0, 0.0), true)
		if route.found():
			planned += 1
	check(planned > 0, "no recreated enemy could plan a route")

	# Leave an inert level behind: its assassins would keep killing the player
	# and resetting the level while later tests run.
	for enemy in after:
		enemy.queue_free()
	manager.unregister_characters()
	await physics_frames(1)


func _any_valid(nodes: Array) -> bool:
	for node in nodes:
		if is_instance_valid(node):
			return true
	return false


## Loads the level, removes its enemies, builds the chase arena far above it and
## puts the player on P. Returns null (after a failed check) when that fails.
func _chase_arena() -> NavArena:
	var level := await load_level(LEVEL)
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	var level_manager: PathfinderManager = level.get_node_or_null("Pathfinder")
	if level_manager != null:
		level_manager.unregister_characters()
	var arena := NavArena.create(self, CHASE, ARENA_ORIGIN, Vector2.ZERO, false, false)
	if not check(player() != null, "no player in the level"):
		return null
	arena.manager.set_player(player())
	arena.set_meta("player_start", player().global_position)
	GameManager.place_player_in_level(arena.center(arena.cell(P)), true)
	await physics_frames(30)
	check(player().is_on_floor(), "the player should stand on its platform")
	return arena


## Puts the player back where the level started it (so it does not fall out of
## the level once the arena is gone) and frees the arena.
func _finish(arena: NavArena) -> void:
	GameManager.place_player_in_level(arena.get_meta("player_start"), true)
	arena.queue_free()
	await physics_frames(2)


## Waits until done() holds; returns the seconds it took, or -1 on timeout or
## when the watched enemy was freed.
func _wait_for(watched: Node, done: Callable) -> float:
	var frames := 0
	var limit := roundi(TIMEOUT_SECONDS * Engine.physics_ticks_per_second)
	while frames < limit:
		await get_tree().physics_frame
		frames += 1
		if not is_instance_valid(watched):
			return -1.0
		if done.call():
			return frames / float(Engine.physics_ticks_per_second)
	return -1.0


func _describe(arena: NavArena, enemy: Enemy) -> String:
	if not is_instance_valid(enemy):
		return "the enemy was freed"
	return "state %s, on %s" % [enemy.fsm.current_state.name, _cell(arena, enemy)]


func _cell(arena: NavArena, enemy: Enemy) -> Vector2i:
	return arena.pathfinder().standing_cell(enemy.get_movement_profile(), enemy.global_position)
