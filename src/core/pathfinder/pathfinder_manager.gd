extends Node2D
class_name PathfinderManager

const GROUP := &"pathfinder_manager"

@export var tile_map: TileMapLayer
@export var debug_draw_path: bool = true
## Build graphs on a worker thread so loading a level does not stall the game.
@export var build_in_background: bool = true

var _player: Player
var _pathfinder: Pathfinder
var _enemies: Array[Enemy] = []


func _ready() -> void:
	add_to_group(GROUP)
	_create_pathfinder()


func set_player(player: Player) -> void:
	if is_instance_valid(player):
		_player = player


func register_character(enemy: Enemy) -> void:
	enemy.init_references(_pathfinder, _player, self)
	_enemies.append(enemy)
	_pathfinder.request_graph(enemy.get_movement_profile())


func register_existing_characters() -> void:
	for node in get_tree().get_nodes_in_group("Enemies"):
		var enemy := node as Enemy
		if enemy != null and not enemy.is_queued_for_deletion():
			register_character(enemy)


func unregister_characters() -> void:
	_enemies.clear()


func update_pathfinder() -> void:
	if _pathfinder:
		_pathfinder.queue_free()
	_create_pathfinder()

	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.init_references(_pathfinder, _player, self)
			_pathfinder.request_graph(enemy.get_movement_profile())


func refresh_blockers() -> void:
	if _pathfinder:
		_pathfinder.refresh_blockers()


func get_pathfinder() -> Pathfinder:
	return _pathfinder


func is_ready_for(enemy: Enemy) -> bool:
	return _pathfinder != null and _pathfinder.is_ready_for(enemy.get_movement_profile())


func _create_pathfinder() -> void:
	_pathfinder = Pathfinder.new(tile_map)
	_pathfinder.name = "Pathfinder"
	_pathfinder.debug_draw = debug_draw_path
	_pathfinder.build_in_background = build_in_background
	add_child(_pathfinder)
