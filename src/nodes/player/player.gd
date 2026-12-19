extends CharacterBody2D
class_name Player

signal player_death
signal jumped

const WIND_SHELTERED: Array[StringName] = [&"SWINGING", &"GRAPPLING", &"DASH", &"SLAM_WINDUP", &"SLAM", &"SLAM_LAND"]
const NO_COYOTE: Array[StringName] = [&"GRAPPLING", &"SWINGING", &"DASH", &"SLAM_WINDUP", &"SLAM"]

@export var movement_data: PlayerMovementData

var last_wall_normal := Vector2.ZERO
var is_attached_to_rope := false
var _knockback_force: float = 100.0
var _knockback_velocity := Vector2.ZERO
var _is_in_knockback: bool = false
var is_dead: bool = false
var _coyote_time_left: float = 0.0
var _rope_grab_time_left: float = 0.0
var _was_on_wall := false
var _launched := false
var _wind_vx := 0.0
var _wind_leaning := false

# a level sets these before the player is in the tree
var abilities: PlayerAbilities:
	get:
		return $Abilities

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var wall_jump_timer: Timer = $WallJumpTimer
@onready var fsm: FSM = $FSM
@onready var ability_visuals: AbilityVisuals = $AbilityVisuals
@onready var downward_cast: ShapeCast2D = $DownwardCast
@onready var jump_sound: AudioStreamPlayer2D = $Sounds/JumpSound
@onready var death_sound: AudioStreamPlayer2D = $Sounds/DeathSound


func _ready() -> void:
	add_to_group("Player")
	fsm.set_host(self)


func _physics_process(delta: float) -> void:
	var wind_push := _apply_wind(delta)
	move_and_slide()
	if wind_push != 0.0:
		if is_on_wall():
			_wind_vx = 0.0
		else:
			velocity.x -= wind_push
	if _launched and velocity.y >= 0.0:
		_launched = false
	_update_wall_state()
	_update_coyote_time(delta)
	_update_rope_grab_buffer(delta)


func _apply_wind(delta: float) -> float:
	if not WindZone.any():
		if _wind_leaning:
			_wind_leaning = false
			animated_sprite_2d.rotation = 0.0
		_wind_vx = 0.0
		return 0.0
	var point := global_position + Vector2(0.0, -13.0)
	var accel := WindZone.wind_at(point)
	_wind_leaning = accel.x != 0.0 or animated_sprite_2d.rotation != 0.0
	animated_sprite_2d.rotation = move_toward(animated_sprite_2d.rotation, clampf(accel.x / 2400.0, -0.2, 0.2), 0.02)
	var state := fsm.current_state.state_name
	if is_attached_to_rope or state in WIND_SHELTERED:
		_wind_vx = 0.0
		return 0.0
	if is_on_floor():
		_wind_vx = 0.0
		var drift := WindZone.ground_drift(point, Input.get_axis("move_left", "move_right") != 0.0)
		velocity.x += drift
		return drift
	var gliding := state == &"GLIDE"
	if gliding:
		accel *= movement_data.glide_wind_scale
	velocity.y += accel.y * delta
	if accel.x == 0.0:
		_wind_vx = move_toward(_wind_vx, 0.0, movement_data.air_resistance * delta)
	else:
		_wind_vx += accel.x * delta
	if gliding:
		_wind_vx = clampf(_wind_vx, -movement_data.glide_wind_speed, movement_data.glide_wind_speed)
	velocity.x += _wind_vx
	return _wind_vx


func teleport(to: Vector2) -> void:
	global_position = to
	# Reset through the server because the player is often hidden here; the camera keeps panning as before.
	RenderingServer.canvas_item_reset_physics_interpolation(get_canvas_item())
	for child in get_children():
		if not child is Camera2D:
			child.reset_physics_interpolation()


func knockback(direction: Vector2, force: float = _knockback_force, should_push_up: bool = false) -> void:
	if is_dead:
		return
	if fsm.current_state.state_name not in ["GRAPPLING", "SWINGING"]:
		fsm.change_state_to(fsm.states["KNOCKBACK"])
	
	_is_in_knockback = true
	var knockback_dir = direction.normalized()
	
	if is_on_floor() and should_push_up:
		knockback_dir.y = -0.8
		knockback_dir = knockback_dir.normalized()
	
	_knockback_velocity = knockback_dir * force
	var knockback_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	knockback_tween.tween_property(self, "_knockback_velocity", Vector2.ZERO, 0.2)
	knockback_tween.tween_callback(func(): _is_in_knockback = false)


func handle_downward_cast() -> void:
	downward_cast.force_shapecast_update()
	
	if downward_cast.is_colliding():
		var collision_count = downward_cast.get_collision_count()
		for i in range(collision_count):
			var collider = downward_cast.get_collider(i)
			if collider:
				var collision_point = downward_cast.get_collision_point(i)
				if collider.is_in_group("Plank"):
					_apply_force_to_plank(collider, collision_point)
				if collider.is_in_group("Chain"):
					_apply_force_to_chain_segment(collider, collision_point)


func _apply_force_to_chain_segment(segment: RigidBody2D, collision_point: Vector2) -> void:
	var player_velocity = velocity
	
	var force_direction = player_velocity.normalized()
	var speed = player_velocity.length()
	
	if speed < 80:
		speed = lerp(0, 1, speed / 80)
	else:
		speed = lerp(1, 2, (speed - 80) / (200 - 80))
	
	var force = force_direction * -500 * speed
	segment.apply_impulse(collision_point - global_position, force)


func _apply_force_to_plank(plank: RigidBody2D, collision_point: Vector2) -> void:
	var plank_center = plank.global_position
	var player_position = global_position
	
	var direction_to_player = player_position - plank_center
	if direction_to_player.y > 0: # player is not on the plank, dont apply force
		return
	
	var force = Vector2(0, -0.8)
	plank.apply_impulse(force, plank.global_position - collision_point)


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		if is_attached_to_rope:
			velocity += get_gravity() * delta * movement_data.gravity_scale * 0.3
		else:
			velocity += get_gravity() * delta * movement_data.gravity_scale


func handle_acceleration(input_axis: float, delta: float) -> void:
	if not is_on_floor(): 
		return
	if input_axis:
		velocity.x = move_toward(velocity.x, movement_data.speed * input_axis, movement_data.acceleration * delta)


func handle_air_acceleration(input_axis: float, delta: float) -> void:
	if is_on_floor():
		return
	if input_axis:
		velocity.x = move_toward(velocity.x, movement_data.speed * input_axis, movement_data.air_acceleration * delta)


func apply_friction(input_axis: float, delta: float) -> void:
	if not input_axis and is_on_floor():
		velocity.x = move_toward(velocity.x, 0, movement_data.friction * delta)


func apply_air_resistance(input_axis: float, delta: float) -> void:
	if not input_axis and not is_on_floor():
		velocity.x = move_toward(velocity.x, 0, movement_data.air_resistance * delta)


func launch(new_velocity: Vector2) -> void:
	_is_in_knockback = false
	_knockback_velocity = Vector2.ZERO
	_coyote_time_left = 0.0
	var hook := get_node_or_null("GrapplingHook")
	if hook and hook.hooked:
		hook.cleanup_current_hook()
	if fsm.current_state.state_name in [&"SLAM", &"SLAM_LAND"]:
		new_velocity *= movement_data.slam_spring_boost
	velocity = new_velocity
	_launched = true
	if fsm.current_state.state_name != "JUMP":
		fsm.change_state_to(fsm.states["JUMP"])


func handle_jump() -> void:
	if _launched:
		return
	if is_on_floor() or can_coyote_jump():
		if wants_to_jump():
			if not jump_sound.is_playing():
				jump_sound.play()
			velocity.y = movement_data.jump_velocity
			_coyote_time_left = 0.0
			jumped.emit()
	else:
		if Input.is_action_just_released("move_up") and velocity.y < movement_data.jump_velocity / 2:
			velocity.y = movement_data.jump_velocity / 2.0


func wants_to_jump() -> bool:
	return Input.is_action_pressed("move_up") and not abilities.is_jump_locked()


func can_coyote_jump() -> bool:
	return _coyote_time_left > 0.0


# Only walking off an edge grants it, so it never adds a second jump or boost.
func _update_coyote_time(delta: float) -> void:
	if is_on_floor():
		_coyote_time_left = movement_data.coyote_time
	elif velocity.y < 0.0 or _is_in_knockback or is_dead \
			or fsm.current_state.state_name in NO_COYOTE:
		_coyote_time_left = 0.0
	else:
		_coyote_time_left = maxf(_coyote_time_left - delta, 0.0)


func update_animations(input_axis: float) -> void:
	if input_axis:
		update_sprite_flip(input_axis)
		animated_sprite_2d.play("run")
	else:
		animated_sprite_2d.play("idle")
		
	if not is_on_floor():
		animated_sprite_2d.play("jump")


func update_sprite_flip(input_axis: float) -> void:
	animated_sprite_2d.flip_h = (input_axis < 0)


func _update_wall_state() -> void:
	var on_wall := is_on_wall_only()
	if on_wall:
		last_wall_normal = get_wall_normal()
	elif _was_on_wall and not is_on_floor():
		wall_jump_timer.start()
	_was_on_wall = on_wall


func end_wall_jump_grace() -> void:
	_was_on_wall = false
	wall_jump_timer.stop()


func wants_to_grab_rope() -> bool:
	if not Input.is_action_just_pressed("attach_rope") and _rope_grab_time_left <= 0.0:
		return false
	return Rope.find_in_reach(self) != null


func _update_rope_grab_buffer(delta: float) -> void:
	if is_attached_to_rope or is_dead:
		_rope_grab_time_left = 0.0
	elif Input.is_action_just_pressed("attach_rope"):
		_rope_grab_time_left = movement_data.rope_grab_buffer
	else:
		_rope_grab_time_left = maxf(_rope_grab_time_left - delta, 0.0)


func can_grapple() -> bool:
	return not is_dead and fsm.current_state.state_name != &"SWINGING"


func _on_hazard_detector_area_entered(_area: Area2D) -> void:
	die()


## Every death goes through here so the hook, the effects and the level restore behave the same each time.
func die() -> void:
	if is_dead:
		return
	_launched = false
	_coyote_time_left = 0.0
	_is_in_knockback = false
	_knockback_velocity = Vector2.ZERO
	fsm.change_state_to_default()
	is_dead = true
	if not death_sound.is_playing():
		death_sound.play()
	emit_signal("player_death")
