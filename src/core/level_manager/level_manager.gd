extends Node2D
class_name LevelManager

const STORABLE := &"storable"
const DEBRIS := &"debris"

@export var camera_limit_left: float = 0
@export var camera_limit_right: float = 10000
@export var camera_limit_top: float = -2000
@export var camera_limit_bottom: float = 0

@export var level_name: String = ""

@export var player_start_point: Marker2D
@export var respawn_height: float = 2000
## how long the player rig's limp body lies there before the level resets
@export var respawn_delay: float = 0.6
@export var abilities: int = 0

var _player: Player
var _pathfinder_manager: PathfinderManager
var _current_checkpoint: NodePath
var _original_nodes_data: Array[StorableRecord] = []
var _is_recreating_nodes: bool = false
var _is_completed: bool = false

var _ghost_recorder: GhostRecorder
var _ghost_playback: GhostPlayback


func _validate_property(property: Dictionary) -> void:
	if property.name == "abilities":
		property.hint = PROPERTY_HINT_FLAGS
		property.hint_string = AbilityCatalog.enum_hint()


func _enter_tree() -> void:
	DepthSpawner.spawn(self)


func _ready() -> void:
	add_to_group("level_manager")
	RestartInput.register()
	GameManager.enter_level(scene_file_path)

	_player = GameManager.get_player()
	_player.player_death.connect(_on_player_death)
	_player.abilities.set_all(abilities)

	_pathfinder_manager = get_node_or_null("Pathfinder") as PathfinderManager
	if _pathfinder_manager:
		_pathfinder_manager.set_player(_player)
		_pathfinder_manager.register_existing_characters()

	_place_player_at_start(true)
	_setup_ghost()
	_store_initial_level_state()
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		checkpoint.checkpoint_activated.connect(_on_checkpoint_activated)
	for exit in get_tree().get_nodes_in_group("level_exit"):
		exit.area_level_completed.connect(complete)


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.player_death.is_connected(_on_player_death):
		_player.player_death.disconnect(_on_player_death)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or _is_recreating_nodes:
		return
	if _player.global_position.y > respawn_height:
		_player.die()
	elif Input.is_action_just_pressed(RestartInput.ACTION) and GameManager.is_player_input_enabled():
		_player.die()


static func of(node: Node) -> LevelManager:
	while node != null and not node is LevelManager:
		node = node.get_parent()
	return node as LevelManager


func map_theme() -> BackgroundTheme:
	var background := get_node_or_null("Background") as Background
	return null if background == null else background.map_theme


## the map's kit, none for classic looks and with depth quality OFF
func kit() -> MapKit:
	var theme := map_theme()
	if theme == null or GameOptions.depth_quality() == DepthQuality.OFF:
		return null
	return theme.kit


func depth() -> DepthDressing:
	return get_node_or_null(NodePath(DepthSpawner.DEPTH_NODE)) as DepthDressing


func is_respawning() -> bool:
	return _is_recreating_nodes


func current_checkpoint() -> Checkpoint:
	return null if _current_checkpoint.is_empty() else get_node_or_null(_current_checkpoint) as Checkpoint


func respawn_position() -> Vector2:
	var checkpoint := current_checkpoint()
	return checkpoint.global_position if checkpoint else player_start_point.global_position


func _place_player_at_start(shown: bool) -> void:
	_apply_camera_limits.call_deferred()
	_player.velocity = Vector2.ZERO
	GameManager.place_player_in_level(respawn_position(), shown)


func _setup_ghost() -> void:
	var enabled := GameOptions.ghost_enabled()
	_ghost_recorder = GhostRecorder.new()
	_ghost_recorder.name = "GhostRecorder"
	add_child(_ghost_recorder)
	_ghost_recorder.setup(_player, self if enabled else null)
	
	if not enabled:
		return
	var best: GhostRun = GhostRun.load_from(GhostRun.path_for_level(_ghost_level_path()))
	if best == null:
		return
	_ghost_playback = GhostPlayback.new()
	_ghost_playback.name = "GhostPlayback"
	add_child(_ghost_playback)
	_ghost_playback.setup(best, _player, self)


func _ghost_level_path() -> String:
	return scene_file_path if scene_file_path != "" else GameManager.current_level


# best times saved before ghosts existed have no recording
func _save_ghost_if_fastest(level_time: float) -> void:
	if _ghost_recorder == null:
		return
	var path := GhostRun.path_for_level(_ghost_level_path())
	var saved: GhostRun = GhostRun.load_from(path)
	if saved != null and saved.level_time <= level_time:
		return
	_ghost_recorder.finish(level_time).save_to(path)


func get_ghost_recorder() -> GhostRecorder:
	return _ghost_recorder


func get_ghost_playback() -> GhostPlayback:
	return _ghost_playback


func _store_initial_level_state() -> void:
	_original_nodes_data.clear()
	for node in get_tree().get_nodes_in_group(STORABLE):
		if node is Node2D and node.scene_file_path != "" and not node.is_queued_for_deletion():
			_original_nodes_data.append(StorableRecord.capture(node))


func _on_player_death() -> void:
	if _is_completed:
		return
	GameAnalytics.track_player_death(level_name, _player.global_position)
	GameManager.session.record.add_death()
	_recreate_nodes()


func _recreate_nodes() -> void:
	if _is_recreating_nodes:
		return
	_is_recreating_nodes = true
	if respawn_delay > 0.0 and GameOptions.rig_enabled():
		await get_tree().create_timer(respawn_delay, true, true).timeout
	GameManager.show_loading_screen(false)
	create_tween().tween_callback(_respawn)


func _respawn() -> void:
	_place_player_at_start(false)
	if _pathfinder_manager:
		_pathfinder_manager.unregister_characters()
	for node in get_tree().get_nodes_in_group(DEBRIS):
		node.queue_free()
	# out of the tree first so the rebuilt copies get their names back
	for node in get_tree().get_nodes_in_group(STORABLE):
		node.get_parent().remove_child(node)
		node.queue_free()
	for record in _original_nodes_data:
		record.rebuild(self)
	if _pathfinder_manager:
		_pathfinder_manager.register_existing_characters()
	GameManager.hide_loading_screen()
	_is_recreating_nodes = false


func _on_checkpoint_activated(checkpoint: Checkpoint) -> void:
	var previous := current_checkpoint()
	if previous and previous != checkpoint:
		previous.set_as_completed()
	_current_checkpoint = checkpoint.get_path()
	SwitchLink.take_snapshot(get_tree())


func is_completed() -> bool:
	return _is_completed


func complete() -> void:
	if _is_completed:
		return
	_is_completed = true
	var level_time := GameManager.get_level_time()
	GameManager.session.record.add_level(scene_file_path, level_time, GameManager.get_best_time_for_level(scene_file_path))
	GameManager.session.record.set_run_time(GameManager.get_current_run_time(), GameManager.get_best_run_time())
	if GameManager.session.is_ranked():
		GameManager.save_level_time()
		# before remove_player_from_level moves the player away
		_save_ghost_if_fastest(level_time)
		GameAnalytics.track_level_completed(level_name, level_time)
	GameManager.remove_player_from_level()
	GameManager.finish_level()


func _apply_camera_limits() -> void:
	if not is_instance_valid(_player):
		return
	var camera := _player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.limit_left = int(camera_limit_left)
		camera.limit_right = int(camera_limit_right)
		camera.limit_top = int(camera_limit_top)
		camera.limit_bottom = int(camera_limit_bottom)
