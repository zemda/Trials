class_name EchoTest
extends TrialsTest
## Echo levels built from text for one test, the level's echo director and a log of where the player was at each echo tick.

const LEVEL_DIR := "user://echo_levels"
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"attach_rope",
		&"jump_off_rope", &"grapple"]

var level: Node
var past := {}
var worst_error := 0.0
var compared := 0
var deaths := 0
var death_clock := -1
var death_spot := Vector2.INF


func open(text: String, label: String) -> Node:
	var result := LevelBuilder.build(text)
	var errors: PackedStringArray = result["errors"]
	if not check(errors.is_empty(), "the test map builds: " + ", ".join(errors)):
		return null
	DirAccess.make_dir_recursive_absolute(LEVEL_DIR)
	var path := LEVEL_DIR.path_join(label + ".tscn")
	ResourceSaver.save(result["scene"], path)
	return await open_scene(path)


func open_scene(path: String) -> Node:
	level = await load_level(path)
	past.clear()
	worst_error = 0.0
	compared = 0
	deaths = 0
	death_clock = -1
	death_spot = Vector2.INF
	if not player().player_death.is_connected(_on_death):
		player().player_death.connect(_on_death)
	return level


func _on_death() -> void:
	deaths += 1
	death_clock = director().clock if director() != null else -1
	death_spot = player().global_position


func director() -> EchoDirector:
	if level == null or not level.has_meta(EchoDirector.META):
		return null
	return level.get_meta(EchoDirector.META) as EchoDirector


func shrines() -> Array[EchoShrine]:
	var found: Array[EchoShrine] = []
	for node in level.get_children():
		if node is EchoShrine:
			found.append(node)
	return found


func wards() -> Array[EchoWard]:
	var found: Array[EchoWard] = []
	for node in level.get_children():
		if node is EchoWard:
			found.append(node)
	return found


func echoes() -> Array[Echo]:
	var found: Array[Echo] = []
	if director() != null:
		found.assign(director().echoes())
	return found


func first_checkpoint_at(cell_x: int) -> Checkpoint:
	for node in get_tree().get_nodes_in_group("checkpoints"):
		if level.is_ancestor_of(node) and floori(node.global_position.x / TILE_SIZE) == cell_x:
			return node
	return null


## Holds exactly these actions for the given ticks, noting each tick.
func hold(actions: Array, ticks: int) -> void:
	for action in ACTIONS:
		if actions.has(action):
			if not Input.is_action_pressed(action):
				press(action)
		elif Input.is_action_pressed(action):
			release(action)
	for i in ticks:
		await get_tree().physics_frame
		note()


func wait(ticks: int) -> void:
	await hold([], ticks)


## At the start of a physics frame the player and the echoes still stand where the last tick left them.
func note() -> void:
	var made := director()
	if made == null:
		return
	if not past.has(made.clock) and made.is_live():
		past[made.clock] = player().global_position
	for echo in made.echoes():
		if echo.state != Echo.State.LIVE or echo.tick != made.clock - echo.delay_ticks or not past.has(echo.tick):
			continue
		worst_error = maxf(worst_error, echo.global_position.distance_to(past[echo.tick]))
		compared += 1


func run_until(done: Callable, limit: int, actions: Array = []) -> int:
	await hold(actions, 0)
	for i in limit:
		await get_tree().physics_frame
		note()
		if done.call():
			return i + 1
	return -1


func shoot_hook(target: Vector2) -> void:
	var hook := player().get_node("GrapplingHook")
	press(&"grapple")
	await get_tree().physics_frame
	note()
	hook.cleanup_current_hook()
	hook.create_hook(hook.global_position, target)
