class_name HoundTest
extends TrialsTest
## Arenas inside a loaded level, so the real player shares their world.

const HOUND := "res://nodes/enemy/hound/Hound.tscn"
const RUNNER := "res://nodes/enemy/hound/HoundRunner.tscn"
const LEAPER := "res://nodes/enemy/hound/HoundLeaper.tscn"
const HOST_LEVEL := "res://levels/level04/Level04.tscn"
const ARENA_ORIGIN := Vector2i(-400, -200)

var level: Node
var player_start := Vector2.ZERO


func host_level() -> Node:
	level = await load_level(HOST_LEVEL)
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	var manager: PathfinderManager = level.get_node_or_null("Pathfinder")
	if manager != null:
		manager.unregister_characters()
	player_start = player().global_position
	await physics_frames(2)
	return level


func arena(rows: Array, origin := ARENA_ORIGIN) -> NavArena:
	var made := NavArena.create(self, rows, origin, Vector2.ZERO, false, false)
	made.manager.set_player(player())
	return made


func spawn(at_arena: NavArena, cell: Vector2i, exports := {}, scene := HOUND) -> Hound:
	var hound: Hound = load(scene).instantiate()
	for key in exports:
		hound.set(key, exports[key])
	at_arena.add_child(hound)
	hound.remove_from_group("storable")
	hound.global_position = at_arena.pathfinder().standing_position(hound.get_movement_profile(), cell)
	hound.reset_physics_interpolation()
	at_arena.manager.register_character(hound)
	return hound


func place_player(at_arena: NavArena, cell: Vector2i, settle := 30) -> void:
	calm_player()
	GameManager.place_player_in_level(at_arena.center(cell), true)
	await physics_frames(settle)


func calm_player() -> void:
	var body := player()
	body._is_in_knockback = false
	body._knockback_velocity = Vector2.ZERO
	body.velocity = Vector2.ZERO
	body.fsm.change_state_to_default()


func finish(at_arena: NavArena) -> void:
	await release_inputs()
	if is_instance_valid(at_arena):
		at_arena.queue_free()
	calm_player()
	GameManager.place_player_in_level(player_start, true)
	await physics_frames(3)


func wait_for(done: Callable, seconds: float) -> float:
	var limit := roundi(seconds * Engine.physics_ticks_per_second)
	for frame in limit:
		await get_tree().physics_frame
		if done.call():
			return (frame + 1) / float(Engine.physics_ticks_per_second)
	return -1.0


func cell_of(at_arena: NavArena, hound: Hound) -> Vector2i:
	return at_arena.pathfinder().standing_cell(hound.get_movement_profile(), hound.global_position)


func ticks_for(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func player_lands(limit: int) -> int:
	var was_airborne := false
	for frame in limit:
		await get_tree().physics_frame
		if not player().is_on_floor():
			was_airborne = true
		elif was_airborne:
			return frame + 1
	return -1
