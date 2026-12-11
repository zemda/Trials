class_name Wisp
extends CharacterBody2D
## A flying enemy that hovers in open air, winds up when it sees the player and
## dashes along a straight line that was locked a moment before. The wind-up is
## the fairness: the player can read it and step aside.
##
## Deliberately not an Enemy: no ground pathfinding, no shooting, and it must not
## join the "Enemies" group, which the pathfinder casts to Enemy.

const WispSprites := preload("res://nodes/enemy/wisp/wisp_sprites.gd")

const WORLD_MASK := 1 | 1024 # World and Moving_platforms
const PLAYER_MASK := 2
# Player origin is at the feet; this is about where a body is hit.
const PLAYER_CHEST := Vector2(0.0, -14.0)
const GIVE_UP_FACTOR := 1.3
const GIVE_UP_COOLDOWN := 0.4

@export var sight_range: float = 200.0
@export var telegraph_time: float = 0.5
## The last part of the telegraph in which the aim no longer follows the player.
@export var lock_time: float = 0.15
@export var dash_speed: float = 520.0
@export var dash_distance: float = 240.0
@export var recover_time: float = 0.7
@export var return_speed: float = 70.0
@export var attack_cooldown: float = 1.2
@export var knockback_force: float = 60.0
@export var bob_height: float = 3.0
@export var bob_period: float = 2.4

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
	sprite.texture = WispSprites.texture()
	fsm.set_host(self)


func _physics_process(delta: float) -> void:
	# Taken here and not in _ready: the level may set the position after add_child.
	if not _has_home:
		home = global_position
		_has_home = true
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func set_home(position_in_world: Vector2) -> void:
	home = position_in_world
	_has_home = true


func get_target() -> Player:
	var target := GameManager.get_player()
	if target == null or not is_instance_valid(target) or target.is_dead:
		return null
	return target


func target_point(target: Player) -> Vector2:
	return target.global_position + PLAYER_CHEST


func can_see(target: Player) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target_point(target), 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func face(direction_x: float) -> void:
	if absf(direction_x) > 0.1:
		sprite.flip_h = direction_x < 0.0


func set_frame(frame: int) -> void:
	sprite.texture = WispSprites.texture(frame)


## Where the planned dash ends, for the aim line: the wall it would stop at or
## the full distance.
func dash_end(direction: Vector2) -> Vector2:
	var end := global_position + direction * dash_distance
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WORLD_MASK)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return end if hit.is_empty() else hit.position
