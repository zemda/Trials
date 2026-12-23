extends Node2D
class_name LevelManager

## the run got further or was set back, a good moment to save it
signal progressed

const GROUP := &"level_manager"
const STORABLE := &"storable"
const DEBRIS := &"debris"
## level objects in it have reset(), called at the moment of death or, where the hit stays, once the picture is black
const RESETS := &"resets"
## no physics ticks between death and respawn
const STANDS_STILL := &"stands_still"
## keep() sets what a checkpoint keeps where that is not the live value
const KEEPS := &"keeps"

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
## off where the act is played without what the act before it gave
@export var carries_abilities := true

## the light of the map, it stays when depth is off
var place_light: PlaceLight

var _player: Player
var _pathfinder_manager: PathfinderManager
var _current_checkpoint: NodePath
var _original_nodes_data: Array[StorableRecord] = []
var _kept_at_start := {}
var _kept := {}
var _keep_pending := false
var _stopped: Array[Node] = []
## for the dice of the next try, 0 until a save asks for it
var _next_seed := 0
var _hit_shown := false
var _is_recreating_nodes: bool = false
var _is_completed: bool = false


func _validate_property(property: Dictionary) -> void:
	if property.name == "abilities":
		property.hint = PROPERTY_HINT_FLAGS
		property.hint_string = AbilityCatalog.enum_hint()


func _enter_tree() -> void:
	# ahead of the children, some roll in their _ready
	if GameManager.session != null:
		seed(GameManager.session.dice_for(scene_file_path))
	DepthSpawner.spawn(self)
	LevelSound.spawn(self)
	if depth() != null:
		place_light = depth().light


func _ready() -> void:
	add_to_group(GROUP)
	RestartInput.register()
	GameManager.enter_level(scene_file_path)

	_player = GameManager.get_player()
	# the level before may have ended with the view resting
	if _player.is_node_ready() and _player.camera.follower == null:
		_player.camera.follow()
	_player.player_death.connect(_on_player_death)
	_player.abilities.set_all(abilities | (GameManager.session.carried if carries_abilities else 0))

	_pathfinder_manager = get_node_or_null("Pathfinder") as PathfinderManager
	if _pathfinder_manager:
		_pathfinder_manager.set_player(_player)
		_pathfinder_manager.register_existing_characters()

	_place_player_at_start(true)
	GhostPlayback.show_best_in(self, _player)
	_store_initial_level_state()
	_kept_at_start = KeptState.capture(self)
	for checkpoint in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		checkpoint.checkpoint_activated.connect(_on_checkpoint_activated)
	for exit in get_tree().get_nodes_in_group(LevelDoneArea.GROUP):
		exit.area_level_completed.connect(complete)


func _exit_tree() -> void:
	if not is_instance_valid(_player):
		return
	_player.abilities.return_lent()
	if _player.player_death.is_connected(_on_player_death):
		_player.player_death.disconnect(_on_player_death)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or _is_recreating_nodes:
		return
	if _player.global_position.y > respawn_height:
		_player.die()
	elif Input.is_action_just_pressed(RestartInput.ACTION) and GameManager.is_player_input_enabled() and not LoadingScreen.is_shown():
		_player.give_up()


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
	_player.velocity = Vector2.ZERO
	GameManager.place_player_in_level(respawn_position(), shown)
	_apply_camera_limits.call_deferred()


func _store_initial_level_state() -> void:
	_original_nodes_data.clear()
	for node in get_tree().get_nodes_in_group(STORABLE):
		if node is Node2D and node.scene_file_path != "" and not node.is_queued_for_deletion():
			_original_nodes_data.append(StorableRecord.capture(node))


func _on_player_death() -> void:
	_hit_shown = _hit_stays()
	if _hit_shown:
		_stand_still()
	else:
		_go_back()
	if _is_completed:
		return
	if not GameManager.session.has_finished(scene_file_path):
		GameAnalytics.track_player_death(level_name, _player.global_position)
		GameManager.session.record.add_death()
	if not _is_recreating_nodes:
		_recreate_nodes()


func _hit_stays() -> bool:
	var info := LevelCatalog.find(scene_file_path)
	return info != null and info.hit_stays


# the marked variables first, then the objects show them
func _go_back() -> void:
	# the player can die in the tick a checkpoint is taken
	if _keep_pending:
		_capture_kept()
	KeptState.apply(self, _kept_at_start)
	KeptState.apply(self, _kept)
	# reset() may switch its own physics on or off
	_move_again()
	for node in _own(RESETS):
		node.reset()
	_stand_still()


func _stand_still() -> void:
	for node in _own(STANDS_STILL):
		if node.is_physics_processing():
			node.set_physics_process(false)
			_stopped.append(node)


func _move_again() -> void:
	for node in _stopped:
		if is_instance_valid(node):
			node.set_physics_process(true)
	_stopped.clear()


func _own(group: StringName) -> Array[Node]:
	return get_tree().get_nodes_in_group(group).filter(is_ancestor_of)


func _recreate_nodes() -> void:
	_is_recreating_nodes = true
	if setback() > 0.0:
		await get_tree().create_timer(setback(), false, true).timeout
	GameManager.show_loading_screen(false)
	if _hit_shown:
		_hit_shown = false
		_go_back()
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_callback(_respawn)


func _respawn() -> void:
	if _next_seed != 0:
		seed(_next_seed)
		_next_seed = 0
	_place_player_at_start(false)
	_move_again()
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
	progressed.emit()


## seconds on the clock that going back to the checkpoint costs
func setback() -> float:
	return respawn_delay if GameOptions.rig_enabled() else 0.0


## what a run needs to come back to this level as if the player had just respawned
func save_state() -> Dictionary:
	# picked ahead, the next try has the same luck now and in a run that goes on later
	if _next_seed == 0:
		_next_seed = randi()
	return {
		"checkpoint": _current_checkpoint,
		"abilities": _player.abilities.granted_flags(),
		"kept": _kept,
		"seed": _next_seed,
	}


func load_state(state: Dictionary) -> void:
	_current_checkpoint = state.checkpoint
	_player.abilities.set_all(state.abilities)
	_kept = state.kept
	_next_seed = state.seed
	_come_back()


# like after a death, only unseen, so nothing stands better than after the restart key
func _come_back() -> void:
	_is_recreating_nodes = true
	_player.is_dead = true
	_stand_still()
	GameManager.show_loading_screen(false)
	# some objects join the level late
	await get_tree().physics_frame
	_go_back()
	for flag: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		flag.restore_look()
	_recreate_nodes()
	await progressed
	_player.camera.cut()


func _on_checkpoint_activated(checkpoint: Checkpoint) -> void:
	var previous := current_checkpoint()
	if previous and previous != checkpoint:
		previous.set_as_completed()
	_current_checkpoint = get_path_to(checkpoint)
	get_tree().call_group(KEEPS, &"keep")
	_keep_pending = true
	_keep_state.call_deferred()


# deferred, other objects hear of the checkpoint on the same signal and saving rolls dice
func _keep_state() -> void:
	if _keep_pending:
		_capture_kept()
	progressed.emit()


func _capture_kept() -> void:
	_keep_pending = false
	_kept = KeptState.changes_since(_kept_at_start, self)


## for what is won between two checkpoints and outlives a death
func keep_now(node: Node) -> void:
	_kept[String(get_path_to(node))] = KeptState.of(node)
	progressed.emit()


func is_completed() -> bool:
	return _is_completed


func complete() -> void:
	if _is_completed:
		return
	_is_completed = true
	if GameManager.session.is_ranked() and not GameManager.session.has_finished(scene_file_path):
		GameAnalytics.track_level_completed(level_name, GameManager.get_level_time())
	GameManager.remove_player_from_level()
	GameManager.finish_scene(scene_file_path)


func _apply_camera_limits() -> void:
	if not is_instance_valid(_player):
		return
	var camera := _player.get_node_or_null("Camera2D") as PlayerCamera
	if camera:
		camera.limit_left = int(camera_limit_left)
		camera.limit_right = int(camera_limit_right)
		camera.limit_top = int(camera_limit_top)
		camera.limit_bottom = int(camera_limit_bottom)
		camera.cut()
