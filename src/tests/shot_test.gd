class_name ShotTest
extends TrialsTest

const LEVEL := "res://levels/level04/Level04.tscn"
const SPITTER := "res://nodes/enemy/spitter/Spitter.tscn"
const LURKER := "res://nodes/enemy/lurker/lurker.tscn"
const ORIGIN := Vector2i(-400, -200)
const CHEST := Vector2(0, -16)

var arena: NavArena
var start: Vector2
var shots: Array[Projectile] = []


func stage(rows: Array) -> void:
	var level := await load_level(LEVEL)
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	var level_manager: PathfinderManager = level.get_node_or_null("Pathfinder")
	if level_manager != null:
		level_manager.unregister_characters()
	arena = NavArena.create(self, rows, ORIGIN, Vector2.ZERO, false, false)
	start = player().global_position
	shots.clear()
	get_tree().current_scene.child_entered_tree.connect(_on_child)
	await physics_frames(2)


func _on_child(child: Node) -> void:
	if child is Projectile:
		shots.append(child)


func put_player(mark: String) -> void:
	GameManager.place_player_in_level(arena.center(arena.cell(mark)), true)
	await physics_frames(20)


func shooter(scene: String, mark: String) -> Enemy:
	var enemy: Enemy = load(scene).instantiate()
	enemy.debug_draw = false
	enemy._gravity_enabled = false
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = arena.center(arena.cell(mark))
	enemy.init_references(null, player(), null)
	enemy.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.remove_from_group("storable")
	await physics_frames(10)
	return enemy


func rearm(enemy: Enemy) -> void:
	enemy._can_shoot = true
	enemy._shoot_timer = 0.0
	enemy._next_plan_frame = 0


func wind_up_ticks(enemy: Enemy) -> int:
	return ceili(enemy.shoot_windup * Engine.physics_ticks_per_second)


## Calls handle_shooting every tick and returns the tick of the first projectile, or -1.
func run_until_shot(enemy: Enemy, limit: int) -> int:
	var before := shots.size()
	for i in limit:
		enemy.velocity = Vector2.ZERO
		enemy.handle_shooting()
		await get_tree().physics_frame
		if shots.size() > before:
			return i
	return -1


## Closest approach of the last projectile to the player's chest while it flies.
func closest_approach(limit: int) -> float:
	if shots.is_empty():
		return INF
	var shot := shots[shots.size() - 1]
	var best := INF
	for i in limit:
		if not is_instance_valid(shot):
			break
		best = minf(best, shot.global_position.distance_to(player().global_position + CHEST))
		await get_tree().physics_frame
	return best


func finish() -> void:
	if get_tree().current_scene.child_entered_tree.is_connected(_on_child):
		get_tree().current_scene.child_entered_tree.disconnect(_on_child)
	await release_inputs()
	GameManager.place_player_in_level(start, true)
	for shot in shots:
		if is_instance_valid(shot):
			shot.queue_free()
	arena.queue_free()
	await physics_frames(2)
