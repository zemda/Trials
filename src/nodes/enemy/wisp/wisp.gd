class_name Wisp
extends CharacterBody2D

const FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/enemy/wisp/wisp_wings_up.svg"),
	preload("res://assets/sprites/enemy/wisp/wisp_wings_down.svg"),
	preload("res://assets/sprites/enemy/wisp/wisp_dash.svg"),
]

const WORLD_MASK := 1 | 1024
const PLAYER_MASK := 2
const PLAYER_CHEST := Vector2(0.0, -14.0)
const GIVE_UP_FACTOR := 1.3
const GIVE_UP_COOLDOWN := 0.4

@export_range(16.0, 800.0, 1.0, "or_greater") var sight_range: float = 200.0
@export_range(0.05, 3.0, 0.01, "or_greater") var telegraph_time: float = 0.5
## The last part of the telegraph in which the aim no longer follows the player.
@export_range(0.0, 1.0, 0.01) var lock_time: float = 0.15
@export_range(50.0, 2000.0, 1.0, "or_greater") var dash_speed: float = 520.0
@export_range(8.0, 1000.0, 1.0, "or_greater") var dash_distance: float = 240.0
## How many cracked blocks a dash breaks.
@export_range(0, 20) var breaks_blocks: int = 2
@export_range(0.05, 5.0, 0.01, "or_greater") var recover_time: float = 0.7
@export_range(10.0, 1000.0, 1.0, "or_greater") var return_speed: float = 70.0
@export_range(0.0, 10.0, 0.01, "or_greater") var attack_cooldown: float = 1.2
@export_range(0.0, 1000.0, 1.0, "or_greater") var knockback_force: float = 60.0
@export_range(0.0, 32.0, 0.5, "or_greater") var bob_height: float = 3.0
@export_range(0.1, 10.0, 0.01, "or_greater") var bob_period: float = 2.4

var home := Vector2.ZERO
var cooldown_left := 0.0
var aim_direction := Vector2.RIGHT
var aim_locked := false
var aim_time_left := 0.0
var hit_player := false

var _has_home := false

@onready var fsm: FSM = $FSM
@onready var sprite: Sprite2D = $Sprite2D
@onready var hit_area: Area2D = $HitArea
@onready var overlay: Node2D = $Overlay


func _ready() -> void:
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = FRAMES[0]
	fsm.set_host(self)


func _physics_process(delta: float) -> void:
	# a respawned wisp gets its position after _ready
	if not _has_home:
		home = global_position
		_has_home = true
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func get_target() -> Player:
	var target := GameManager.get_player()
	if target == null or not is_instance_valid(target) or target.is_dead:
		return null
	return target


func target_point(target: Player) -> Vector2:
	return target.global_position + PLAYER_CHEST


func can_see(target: Player) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target_point(target), 1, SwitchTarget.see_through_bodies(get_tree()))
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func face(direction_x: float) -> void:
	if absf(direction_x) > 0.1:
		sprite.flip_h = direction_x < 0.0


func set_frame(frame: int) -> void:
	sprite.texture = FRAMES[clampi(frame, 0, FRAMES.size() - 1)]


func dash_end(direction: Vector2) -> Vector2:
	var end := global_position + direction * dash_distance
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WORLD_MASK)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return end if hit.is_empty() else hit.position
