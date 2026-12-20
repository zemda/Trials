class_name MothSwarm
extends Node2D

const CHEST := Vector2(0.0, -14.0)
const LIGHT_GROUP := &"light_source"

## the player's distance from the centre inside which it follows them
@export_range(16.0, 800.0, 1.0, "or_greater") var sight_range: float = 240.0
@export_range(10.0, 400.0, 1.0, "or_greater") var drift_speed: float = 70.0
## how close a lit light has to be for the centre to leave the player for it
@export_range(16.0, 800.0, 1.0, "or_greater") var draw_range: float = 160.0
@export_range(10.0, 400.0, 1.0, "or_greater") var draw_speed: float = 90.0
## the dense middle that kills, the loose moths outside it do nothing
@export_range(4.0, 64.0, 0.5) var core_radius: float = 20.0
@export_range(8.0, 128.0, 0.5) var edge_radius: float = 44.0
@export_range(1, 64) var moth_count: int = 14
@export_range(8.0, 128.0, 0.5) var orbit_radius: float = 40.0
## radians per second round a light
@export_range(0.2, 8.0, 0.1) var orbit_speed: float = 1.8

var home := Vector2.ZERO
## the light it is drawn to or circles while it burns
var light: Node2D

@onready var fsm: FSM = $FSM
@onready var cloud: MothCloud = $Cloud


func _ready() -> void:
	home = global_position
	cloud.setup(moth_count, edge_radius)
	($Core/CollisionShape2D.shape as CircleShape2D).radius = core_radius
	fsm.set_host(self)


func _physics_process(_delta: float) -> void:
	var target := get_target()
	if target != null and global_position.distance_to(target.global_position + CHEST) <= core_radius:
		target.die()


func is_harmful() -> bool:
	return true


func get_target() -> Player:
	var target := GameManager.get_player()
	if target == null or not is_instance_valid(target) or target.is_dead:
		return null
	return target


func player_in_sight() -> bool:
	var target := get_target()
	return target != null and global_position.distance_to(target.global_position + CHEST) <= sight_range


## the nearest lit light whose flame is inside draw_range
func lit_light_in_range() -> Node2D:
	var best: Node2D = null
	var best_distance := draw_range
	for light: Node2D in get_tree().get_nodes_in_group(LIGHT_GROUP):
		var distance := global_position.distance_to(light.light_position())
		if light.is_lit() and distance <= best_distance:
			best = light
			best_distance = distance
	return best


func steer_toward(point: Vector2, speed: float, delta: float) -> void:
	global_position = global_position.move_toward(point, speed * delta)
