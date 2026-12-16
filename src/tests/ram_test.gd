class_name RamTest
extends TrialsTest
## Arenas inside a loaded level, so the real player shares their world. 'B' in a row is a cracked block.

const RAM := "res://nodes/enemy/ram/Ram.tscn"
const CRACKED := "res://nodes/environment/world/cracked_block/CrackedBlock.tscn"
const SPIKES := "res://nodes/environment/traps/spikes.tscn"
const STALACTITE := "res://nodes/environment/traps/stalactite/stalactite.tscn"
const CRUSHER := "res://nodes/environment/traps/crusher/crusher.tscn"
const HOST_LEVEL := "res://levels/level04/Level04.tscn"
const ARENA_ORIGIN := Vector2i(-400, -200)

var level: Node
var player_start := Vector2.ZERO
var deaths := 0


func host_level() -> Node:
	level = await load_level(HOST_LEVEL)
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	var manager: PathfinderManager = level.get_node_or_null("Pathfinder")
	if manager != null:
		manager.unregister_characters()
	player_start = player().global_position
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await physics_frames(2)
	return level


func _count_death() -> void:
	deaths += 1


func arena(rows: Array, origin := ARENA_ORIGIN) -> NavArena:
	var made := NavArena.create(self, rows, origin, Vector2.ZERO, false, false)
	made.manager.set_player(player())
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "B":
				var block: Node2D = load(CRACKED).instantiate()
				made.add_child(block)
				block.remove_from_group("storable")
				block.global_position = made.center(origin + Vector2i(x, y))
	return made


func spawn(at_arena: NavArena, cell: Vector2i, exports := {}) -> Ram:
	var ram: Ram = load(RAM).instantiate()
	for key in exports:
		ram.set(key, exports[key])
	at_arena.add_child(ram)
	ram.remove_from_group("storable")
	ram.global_position = feet(at_arena, cell)
	ram.reset_physics_interpolation()
	at_arena.manager.register_character(ram)
	return ram


func feet(at_arena: NavArena, cell: Vector2i) -> Vector2:
	return at_arena.center(cell) + Vector2(0.0, 8.0)


func spikes(at_arena: NavArena, first: Vector2i, count: int) -> void:
	var offset := 0
	while offset < count:
		var start := first + Vector2i(mini(offset, count - 4), 0)
		var node: Node2D = load(SPIKES).instantiate()
		at_arena.add_child(node)
		node.global_position = Vector2(start * TILE_SIZE) + Vector2(16.0, 0.0)
		offset += 4


func blocks(at_arena: NavArena) -> Array[CrackedBlock]:
	var found: Array[CrackedBlock] = []
	for node in at_arena.get_children():
		if node is CrackedBlock and not node.is_queued_for_deletion():
			found.append(node)
	return found


func place_player(at_arena: NavArena, cell: Vector2i, settle := 30) -> void:
	calm_player()
	GameManager.place_player_in_level(at_arena.center(cell) + Vector2(0.0, 5.0), true)
	await physics_frames(settle)


func calm_player() -> void:
	var body := player()
	body.is_dead = false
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


func wait_for(done: Callable, seconds: float) -> int:
	var limit := roundi(seconds * Engine.physics_ticks_per_second)
	for frame in limit:
		await get_tree().physics_frame
		if done.call():
			return frame + 1
	return -1


func ticks_for(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)


func stand(x: float, feet_y: float, settle := 6) -> void:
	calm_player()
	GameManager.place_player_in_level(Vector2(x, feet_y - Ram.PLAYER_FEET), true)
	await physics_frames(settle)


func floor_y(at_arena: NavArena, row: int) -> float:
	return at_arena.center(Vector2i(0, ARENA_ORIGIN.y + row)).y - 8.0


func force_charge(ram: Ram, direction: int) -> void:
	ram.charge_direction = direction
	ram.facing = direction
	ram.fsm.change_state(ram.fsm.get_node("state_charge"))


func state_is(ram: Ram, state: StringName) -> Callable:
	return func() -> bool: return is_instance_valid(ram) and ram.state_name() == state


func knocked() -> bool:
	return player()._is_in_knockback


func hazards(on: bool) -> void:
	var detector := player().get_node_or_null("HazardDetector") as Area2D
	if detector != null:
		detector.set_deferred("monitoring", on)
	await physics_frames(3)
