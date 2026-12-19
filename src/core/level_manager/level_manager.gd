extends Node2D
class_name LevelManager


@export var camera_limit_left: float = 0
@export var camera_limit_right: float = 10000
@export var camera_limit_top: float = -2000
@export var camera_limit_bottom: float = 0

@export var level_name: String = ""

@export var player_start_point: Marker2D
@export var respawn_height: float = 2000
@export_flags("Dash", "Glide", "Slam") var abilities: int = 0

var _player: Player
var _checkpoints: Array = []
var _pathfinder_manager = null

var _current_checkpoint = null
var _checkpoint_data: Dictionary = {}

var _original_nodes_data: Array = [] # stores enemies, TODO will store also one time grappling points, destroyable platforms, ...
var _is_recreating_nodes: bool = false
var _is_completed: bool = false

var _ghost_recorder: GhostRecorder
var _ghost_playback: GhostPlayback


func _ready() -> void:
	add_to_group("level_manager")
	
	GameManager.enter_level(scene_file_path)
	print("LevelManager: Initialized ", scene_file_path)
	
	_player = GameManager.get_player()
	_player.player_death.connect(_on_player_death)
	_player.abilities.set_all(abilities)
	
	_pathfinder_manager = get_node("Pathfinder")
	if _pathfinder_manager:
		_pathfinder_manager.set_player(_player)
		_pathfinder_manager.register_existing_characters()
	
	_place_player_at_start(true)
	_setup_ghost()
	
	await get_tree().create_timer(0.3).timeout
	_store_initial_level_state()
	call_deferred("_find_and_register_checkpoints")


func _process(_delta: float) -> void:
	if _player and not _is_recreating_nodes and _player.global_position.y > respawn_height:
		_player.die()


func _place_player_at_start(pvisible: bool = true) -> void:
	call_deferred("_apply_camera_limits")
	_player.velocity = Vector2.ZERO
	if _current_checkpoint == null:
		GameManager.place_player_in_level(player_start_point.global_position, pvisible)
	else:
		var checkpoint_node = get_node_or_null(_current_checkpoint)
		if is_instance_valid(checkpoint_node):
			GameManager.place_player_in_level(checkpoint_node.global_position, pvisible)
		else:
			GameManager.place_player_in_level(player_start_point.global_position, pvisible)


func _setup_ghost() -> void:
	_ghost_recorder = GhostRecorder.new()
	_ghost_recorder.name = "GhostRecorder"
	add_child(_ghost_recorder)
	_ghost_recorder.setup(_player)
	
	if not GameOptions.ghost_enabled():
		return
	var best: GhostRun = GhostRun.load_from(GhostRun.path_for_level(_ghost_level_path()))
	if best == null:
		return
	_ghost_playback = GhostPlayback.new()
	_ghost_playback.name = "GhostPlayback"
	add_child(_ghost_playback)
	_ghost_playback.setup(best, _player)


# The scene path is reliable here; current_scene still points at the previous scene during _ready.
func _ghost_level_path() -> String:
	return scene_file_path if scene_file_path != "" else GameManager.current_level


# The ghost is the fastest recorded run; best times saved before ghosts existed have no recording.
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
	_original_nodes_data = []
	var nodes = get_tree().get_nodes_in_group("storable")
	for node in nodes:
		if is_instance_valid(node) and node.scene_file_path != "":
			var data = {
				"scene_path": node.scene_file_path,
				"position": node.global_position,
				"parent_path": node.get_parent().get_path()
			}
			if node is HookPoint:
				data["x_scale"] = node.x_scale
				data["is_one_time_use"] = node.is_one_time_use
				data["one_time_use_chance"] = node.one_time_use_chance
				data["rotation"] = node.rotation
			if node is DestructiblePlatform:
				data["platform_length"] = node.platform_length
				data["destruction_time"] = node.destruction_time
			if node is Enemy:
				data["_shoot_cooldown"] = node._shoot_cooldown
				data["shoot_windup"] = node.shoot_windup
				data["move_speed"] = node.move_speed
				data["jump_speed"] = node.jump_speed
				data["aim_lead"] = node.aim_lead
				data["stay_in_place"] = node.stay_in_place
				if node is Assasin:
					data["should_wander"] = node.should_wander
					data["fuse_time"] = node.fuse_time
					data["blast_radius"] = node.blast_radius
			if node is Wisp or node is CrackedBlock or node is Spider or node is Hound or node is Ram:
				data["exports"] = _exported_values(node)
			if node is Spider or node is Ram:
				data["position"] = node.home
			_original_nodes_data.append(data)


func _exported_values(node: Node) -> Dictionary:
	var values := {}
	for property in node.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			values[property["name"]] = node.get(property["name"])
	return values


func _recreate_nodes() -> void:
	if _is_recreating_nodes:
		return
	_is_recreating_nodes = true
	
	GameManager.show_loading_screen(false)
	
	var tween = create_tween()
	
	# 1 - Reset player position
	tween.tween_callback(func():
		_place_player_at_start(false)
		GameManager.update_loading_progress(0.3)
	)
	#tween.tween_interval(0.5)
	
	# 2 - Clear existing entities
	tween.tween_callback(func():
		if _pathfinder_manager:
			_pathfinder_manager.unregister_characters()
		
		var current_storable_nodes = get_tree().get_nodes_in_group("storable")
		current_storable_nodes += get_tree().get_nodes_in_group("debris")
		for node in current_storable_nodes:
			if is_instance_valid(node):
				node.queue_free()
		
		GameManager.update_loading_progress(0.6)
	)
	#tween.tween_interval(0.5)
	
	# 3 - Recreate entities
	tween.tween_callback(func():
		for data in _original_nodes_data:
			if data["scene_path"] and data["scene_path"] != "":
				var scene = load(data["scene_path"])
				if scene:
					var instance = scene.instantiate()
					
					if instance is HookPoint:
						instance.x_scale = data["x_scale"]
						instance.x_scale = data["x_scale"]
						instance.is_one_time_use = data["is_one_time_use"]
						instance.one_time_use_chance = data["one_time_use_chance"]
						instance.rotation = data["rotation"]
					
					elif instance is DestructiblePlatform:
						instance.platform_length = data["platform_length"]
						instance.destruction_time = data["destruction_time"]
						instance._original_position = data["position"]
						instance.global_position = data["position"]
					
					elif instance is Enemy:
						instance._shoot_cooldown = data["_shoot_cooldown"]
						instance.shoot_windup = data["shoot_windup"]
						instance.move_speed = data["move_speed"]
						instance.jump_speed = data["jump_speed"]
						instance.aim_lead = data["aim_lead"]
						instance.stay_in_place = data["stay_in_place"]
						if instance is Assasin:
							instance.should_wander = data["should_wander"]
							instance.fuse_time = data["fuse_time"]
							instance.blast_radius = data["blast_radius"]
						if instance is Hound or instance is Ram:
							for property in data["exports"]:
								instance.set(property, data["exports"][property])
					elif instance is Wisp or instance is CrackedBlock or instance is Spider:
						for property in data["exports"]:
							instance.set(property, data["exports"][property])
					var parent = get_node_or_null(data["parent_path"])
					if parent:
						parent.add_child(instance)
					else:
						get_tree().current_scene.add_child(instance)
					instance.global_position = data["position"]
					instance.reset_physics_interpolation()
		
		GameManager.update_loading_progress(0.8)
	)
	#tween.tween_interval(0.5)
	
	# 4 - Final setup
	tween.tween_callback(func():
		_on_enemies_recreated()
		GameManager.update_loading_progress(1.0)
	)
	#tween.tween_interval(0.5)
	
	tween.tween_callback(func():
		GameManager.hide_loading_screen()
		_is_recreating_nodes = false
	)
	
	tween.play()


func _on_player_death() -> void:
	if _is_completed:
		return
	GameAnalytics.track_player_death(level_name, _player.global_position)
	GameManager.session.record.add_death()
	_recreate_nodes()


func _on_enemies_recreated() -> void:
	if _pathfinder_manager:
		_pathfinder_manager.register_existing_characters()


func _find_and_register_checkpoints():
	await get_tree().process_frame
	
	_checkpoints = get_tree().get_nodes_in_group("checkpoints")
	#print("LevelManager: Found ", _checkpoints.size(), " checkpoints")
	
	for checkpoint in _checkpoints:
		checkpoint.checkpoint_activated.connect(_on_checkpoint_activated)
		_register_checkpoint(checkpoint)
		if checkpoint.is_latest():
			_on_checkpoint_activated(checkpoint)


func _register_checkpoint(checkpoint_node, data = {}):
	var checkpoint_id = checkpoint_node.get_path()
	_checkpoint_data[checkpoint_id] = data
	#print("LevelManager: Registered checkpoint at ", checkpoint_id)


func _on_checkpoint_activated(checkpoint) -> void:
	if _current_checkpoint:
		var cp = get_node_or_null(_current_checkpoint)
		if is_instance_valid(cp) and cp != checkpoint:
			cp.set_as_completed()
	
	_current_checkpoint = checkpoint.get_path()
	SwitchLink.take_snapshot(get_tree())
	print("LevelManager: Activated checkpoint at ", _current_checkpoint)


func is_completed() -> bool:
	return _is_completed


func complete() -> void:
	if _is_completed:
		return
	_is_completed = true
	var level_time = GameManager.get_level_time()
	GameManager.session.record.add_level(scene_file_path, level_time, GameManager.get_best_time_for_level(scene_file_path))
	GameManager.session.record.set_run_time(GameManager.get_current_run_time(), GameManager.get_best_run_time())

	if GameManager.session.is_ranked():
		GameManager.save_level_time()
		# Must happen before remove_player_from_level() moves the player away.
		_save_ghost_if_fastest(level_time)
		GameAnalytics.track_level_completed(level_name, level_time)
	
	GameManager.remove_player_from_level()
	GameManager.finish_level()


func _on_level_exit() -> void:
	GameManager.remove_player_from_level()


func _apply_camera_limits() -> void:
	if _player and is_instance_valid(_player):
		var camera = _player.get_node_or_null("Camera2D")
		if camera:
			camera.limit_left = camera_limit_left
			camera.limit_right = camera_limit_right
			camera.limit_top = camera_limit_top
			camera.limit_bottom = camera_limit_bottom


func register_level_completed(area: Area2D) -> void:
	area.body_entered.connect(func(body):
		if body is Player and not body.is_dead:
			complete()
	)
