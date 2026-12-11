extends Node2D
class_name PathfinderManager
## Per-level owner of the Pathfinder. LevelManager hands it the player and the
## enemies; registering an enemy gives it the pathfinder and starts building the
## navigation graph for its movement profile (once per distinct profile).

@export var tile_map: TileMapLayer
@export var debug_draw_path: bool = true
## Build graphs on a worker thread so loading a level does not stall the game.
## Enemies stay idle until their graph is ready.
@export var build_in_background: bool = true

var _player: Player
var _pathfinder: Pathfinder
var _enemies: Array[Enemy] = []


func _ready() -> void:
	_create_pathfinder()


func set_player(player_ref):
	if is_instance_valid(player_ref):
		_player = player_ref
		return true
	else:
		return false


func register_character(enemy: Enemy) -> void:
	enemy.init_references(_pathfinder, _player, self)
	_enemies.append(enemy)
	_pathfinder.request_graph(enemy.get_movement_profile())


func register_existing_characters() -> void:
	var all_characters = get_tree().get_nodes_in_group("Enemies")
	for character in all_characters:
		register_character(character)


func unregister_characters() -> void:
	_enemies.clear()


## Rebuilds navigation from the current tile map, e.g. after editing it at runtime.
func update_pathfinder() -> void:
	if _pathfinder:
		_pathfinder.queue_free()
	_create_pathfinder()

	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.init_references(_pathfinder, _player, self)
			_pathfinder.request_graph(enemy.get_movement_profile())


func get_pathfinder() -> Pathfinder:
	return _pathfinder


## True once the graph for this enemy's movement profile is built.
func is_ready_for(enemy: Enemy) -> bool:
	return _pathfinder != null and _pathfinder.is_ready_for(enemy.get_movement_profile())


func _create_pathfinder() -> void:
	_pathfinder = Pathfinder.new(tile_map)
	_pathfinder.name = "Pathfinder"
	_pathfinder.debug_draw = debug_draw_path
	_pathfinder.build_in_background = build_in_background
	add_child(_pathfinder)
