extends CharacterBody2D
class_name Enemy

@export var debug_draw: bool = true

## Run speed in px/s. The pathfinder plans this enemy's routes with it.
@export_range(20.0, 400.0) var move_speed: float = 160.0:
	set(value):
		move_speed = value
		_speed = value
		_movement_profile = null
## Upward speed of a full jump in px/s. It decides the whole arc, and so which
## ledges and gaps this enemy can take. At the usual run speed 250 clears a
## 2 tile step and a 4 tile gap, 375 clears 4 and 7, 470 clears 6 and 9.
## Enemies with different values get routes of their own.
@export_range(100.0, 800.0) var jump_speed: float = 375.0:
	set(value):
		jump_speed = value
		_jump_force = value
		_movement_profile = null

## Never walks or jumps; it still watches the player and attacks.
@export var stay_in_place: bool = false

@onready var _wall_raycast: RayCast2D = $WallDetection
@onready var _player_raycast: RayCast2D = $PlayerDetection
@onready var fsm: FSM = $FSM

var _player: Player
var _path_finder: Pathfinder
var _path_finder_manager: PathfinderManager
# Run speed and jump launch speed; the pathfinder plans with exactly these.
var _speed: float = 160.0
var _jump_force: float = 375.0
var _movement_profile: MovementProfile


var _player_visible: bool = false
var _player_behind_wall: bool = false
var _player_chasing_distance: float = 320.0 # TODO use this var, test the distances etc
var _player_last_known_position: Vector2 = Vector2(-9999999, -9999999)  # NO_TARGET constant


var _ceiling_position: Vector2 = Vector2.ZERO
var _max_ceiling_distance: float = 112.0
var _gravity_enabled: bool = true


@export var _projectile_scene: PackedScene
var _can_shoot: bool = true
@export_range(0.1, 100.0) var _shoot_cooldown: float = 1.5
var _shoot_timer: float = 0.0
var _shoot_range: float = 200.0
## Seconds the enemy telegraphs a shot before it leaves; 0 fires at once.
@export_range(0.0, 3.0) var shoot_windup: float = 0.35
## How much of the player's running is aimed ahead of: 0 = where they are now, 1 = full lead.
@export_range(0.0, 1.0) var aim_lead: float = 0.75

const MAX_AIM_LEAD: float = 48.0
const WINDUP_CANCEL_RANGE: float = 1.25
const WINDUP_TINT: Color = Color(1.0, 0.35, 0.12)
const WINDUP_SWELL: float = 0.25

var _windup_left: float = 0.0
var _winding_up: bool = false
var _sprite_base_scale: Vector2 = Vector2.ONE
var _windup_cue: WindupCue


func _ready() -> void:
	add_to_group("Enemies")
	add_to_group("storable")
	fsm.set_host(self)


func _physics_process(delta: float) -> void:
	update_raycasts()
	update_player_detection(delta)
	
	if _gravity_enabled:
		apply_gravity(delta)
	
	move_and_slide()
	
	update_shooting(delta)
	
	if velocity.x < 0:
		$Sprite2D.flip_h = true
	elif velocity.x > 0:
		$Sprite2D.flip_h = false
	
	if debug_draw:
		queue_redraw()


func apply_gravity(delta: float) -> void:
	if not is_on_floor() and _gravity_enabled:
		velocity += get_gravity() * delta


func init_references(pf: Pathfinder, player: Player, pfm: PathfinderManager) -> void:
	_path_finder = pf
	_player = player
	_path_finder_manager = pfm


## How this enemy moves, for the pathfinder. Built once, from _speed, _jump_force,
## gravity and the collision shape; change those before the first call.
func get_movement_profile() -> MovementProfile:
	if _movement_profile == null:
		_movement_profile = MovementProfile.from_body(self, _speed, _jump_force)
	return _movement_profile


func update_raycasts() -> void:
	if _player != null:
		var target_pos = (_player.global_position - global_position).normalized()
		_player_raycast.target_position = target_pos * 25 * 16
		_wall_raycast.target_position = target_pos * 25 * 16
	
	_player_raycast.force_raycast_update()
	_wall_raycast.force_raycast_update()
	
	_player_visible = is_player_visible()
	_player_behind_wall = is_player_behind_walls()


func update_player_detection(_delta: float) -> void:
	if _player == null:
		return
	
	if _player_visible or _player_behind_wall:
		_player_last_known_position = _player.global_position


func is_player_visible() -> bool:
	if _player == null:
		return false
		
	if _player_raycast.is_colliding() and _player_raycast.get_collider() == _player:
		if _wall_raycast.is_colliding():
			var wall_distance = _wall_raycast.get_collision_point().distance_to(global_position)
			var player_distance = _player.global_position.distance_to(global_position)
			return wall_distance > player_distance
		return true
	return false


func is_player_behind_walls() -> bool:
	if _player == null or _player_visible:
		return false
	
	if _wall_raycast.is_colliding() and \
		_player_raycast.is_colliding() and \
		global_position.distance_to(_player.global_position) < 160:
		return true
	return false


func can_shoot_at_player() -> bool:
	if not _can_shoot or not _projectile_scene or _player == null:
		return false
		
	var distance_to_player = global_position.distance_to(_player.global_position)
	if distance_to_player > _shoot_range:
		return false
	
	if not _player_visible:
		return false
	
	return true


func shoot(target_position: Vector2) -> void:
	if not _can_shoot or not _projectile_scene:
		return
	
	var projectile = _projectile_scene.instantiate()
	
	if get_tree().current_scene:
		get_tree().current_scene.add_child(projectile)
	else:
		get_parent().add_child(projectile)
	
	projectile.is_shooter_on_ceiling = fsm.current_state.state_name == "LURKING"
	projectile.global_position = global_position
	projectile.launch(target_position, global_position)
	
	_can_shoot = false
	_shoot_timer = 0.0


func update_shooting(delta: float) -> void:
	if _winding_up:
		_update_windup(delta)
	
	if not _can_shoot:
		_shoot_timer += delta
		if _shoot_timer >= _shoot_cooldown:
			_can_shoot = true


func handle_shooting() -> void:
	if _winding_up or not can_shoot_at_player():
		return
	if shoot_windup <= 0.0:
		_fire_at_player()
	else:
		_start_windup()


func is_winding_up() -> bool:
	return _winding_up


## Where a shot fired now should land: the player's chest, plus a lead along
## their running so a moving player is hit where they will be.
func get_aim_target() -> Vector2:
	var target := _player.global_position + Vector2(0.0, -16.0)
	if aim_lead > 0.0 and _projectile_scene:
		var probe: Node = _projectile_scene.instantiate()
		probe.is_shooter_on_ceiling = fsm.current_state.state_name == "LURKING"
		var flight_time: float = probe.get_flight_time(target, global_position)
		probe.free()
		target.x += clampf(_player.velocity.x * flight_time * aim_lead, -MAX_AIM_LEAD, MAX_AIM_LEAD)
	return target


func _fire_at_player() -> void:
	shoot(get_aim_target())


func _start_windup() -> void:
	_winding_up = true
	_windup_left = shoot_windup
	var sprite: Node2D = $Sprite2D
	_sprite_base_scale = sprite.scale
	if _windup_cue == null:
		_windup_cue = WindupCue.new()
		add_child(_windup_cue)
	_windup_cue.visible = true
	_apply_windup_look(0.0)


func _update_windup(delta: float) -> void:
	var out_of_reach := _player == null or not _player_visible \
			or global_position.distance_to(_player.global_position) > _shoot_range * WINDUP_CANCEL_RANGE
	if out_of_reach or not _can_shoot:
		_end_windup()
		return
	_windup_left -= delta
	if _windup_left > 0.0:
		_apply_windup_look(1.0 - _windup_left / shoot_windup)
		return
	_end_windup()
	_fire_at_player()


func _end_windup() -> void:
	_winding_up = false
	var sprite: Node2D = $Sprite2D
	sprite.modulate = Color.WHITE
	sprite.scale = _sprite_base_scale
	if _windup_cue:
		_windup_cue.visible = false


# The Sprite2D is tinted and scaled, never the body: the collision must not change.
func _apply_windup_look(progress: float) -> void:
	var sprite: Node2D = $Sprite2D
	var pulse := 0.5 + 0.5 * sin(progress * TAU * 3.0)
	sprite.modulate = Color.WHITE.lerp(WINDUP_TINT, clampf(progress * 1.5, 0.0, 1.0) * (0.7 + 0.3 * pulse))
	sprite.scale = _sprite_base_scale * (1.0 + WINDUP_SWELL * progress)
	_windup_cue.progress = progress
	_windup_cue.position = (_player.global_position - global_position).normalized() * 7.0 if _player else Vector2.ZERO


func find_ceiling() -> bool:
	var space_state = get_world_2d().direct_space_state
	var start_pos = global_position
	var end_pos = start_pos + Vector2(0, -_max_ceiling_distance)
	
	var query = PhysicsRayQueryParameters2D.create(start_pos, end_pos)
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	
	if result and result.has("position"):
		_ceiling_position = result.position
		return true
	
	return false


func _draw() -> void:
	if not debug_draw or not OS.is_debug_build():
		return
	
	var debug_text = "State: " + str(fsm.current_state.state_name)
	draw_string(ThemeDB.fallback_font, Vector2(-70, -50), debug_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	
	if _player != null:
		# Green = directly visible, Gray = behind wall but chaseable, Red = not visible
		var status_color
		if _player_visible:
			status_color = Color.GREEN
		elif _player_behind_wall:
			status_color = Color.GRAY
		else:
			status_color = Color.RED
			
		draw_circle(Vector2(0, -10), 3.0, status_color)
