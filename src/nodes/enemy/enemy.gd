class_name Enemy
extends CharacterBody2D

## Run speed in px/s, the pathfinder plans this enemy's routes with it
@export_range(20.0, 400.0) var move_speed: float = 160.0:
	set(value):
		move_speed = value
		_speed = value
		_movement_profile = null
## Upward speed of a full jump in px/s, it decides which ledges and gaps the enemy can take
@export_range(100.0, 800.0) var jump_speed: float = 375.0:
	set(value):
		jump_speed = value
		_movement_profile = null
## Never walks or jumps, it still watches the player and attacks
@export var stay_in_place: bool = false
@export var debug_draw: bool = false

@export_group("Shooting")
@export var projectile_scene: PackedScene
@export_range(0.1, 100.0) var _shoot_cooldown: float = 1.5
## Seconds a shot is telegraphed before it leaves, 0 fires at once
@export_range(0.0, 3.0) var shoot_windup: float = 0.35
## How far ahead of the player it aims: 0 where they are, 1 where they will be
@export_range(0.0, 1.0) var aim_lead: float = 1.0

var weapon: ProjectileWeapon

var _player: Player
var _path_finder: Pathfinder
# the speed the route follower runs at, the hound slows it down to keep its pack spaced
var _speed: float = 160.0
var _movement_profile: MovementProfile
var _gravity_enabled: bool = true

@onready var fsm: FSM = $FSM
@onready var sprite: AnimatedSprite2D = get_node_or_null("Sprite2D")
@onready var vision: PlayerVision = get_node_or_null("Vision")


func _ready() -> void:
	add_to_group("Enemies")
	add_to_group("storable")
	if projectile_scene != null:
		weapon = ProjectileWeapon.new(self)
	fsm.set_host(self)


func _physics_process(delta: float) -> void:
	if vision != null:
		vision.update(get_player())
	apply_gravity(delta)
	move_and_slide()
	if weapon != null:
		weapon.update(delta)
	if velocity.x != 0.0:
		sprite.flip_h = velocity.x < 0.0
	if debug_draw and DebugTools.enabled():
		queue_redraw()


func apply_gravity(delta: float) -> void:
	if not is_on_floor() and _gravity_enabled:
		velocity += get_gravity() * delta


func init_references(pf: Pathfinder, player: Player, _manager: PathfinderManager = null) -> void:
	_path_finder = pf
	_player = player


func get_movement_profile() -> MovementProfile:
	if _movement_profile == null:
		_movement_profile = MovementProfile.from_body(self, move_speed, jump_speed)
	return _movement_profile


func get_player() -> Player:
	return _player if is_instance_valid(_player) else null


## a ward bounces the player off it while this is true
func is_harmful() -> bool:
	return false


## a shot turned back by a ward reached it
func shot_down() -> void:
	pass


## True while it shoots down from a ceiling with a fixed arc
func is_hanging() -> bool:
	return false


func create_motion_tween() -> Tween:
	var tween := create_tween()
	if is_physics_interpolated_and_enabled():
		tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return tween


func _draw() -> void:
	if not debug_draw or not DebugTools.enabled():
		return
	if fsm.current_state != null:
		draw_string(ThemeDB.fallback_font, Vector2(-70, -50), "State: %s" % fsm.current_state.state_name,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	if vision != null and get_player() != null:
		var seen := Color.GREEN if vision.sees_player else Color.GRAY if vision.player_behind_wall else Color.RED
		draw_circle(Vector2(0, -10), 3.0, seen)
