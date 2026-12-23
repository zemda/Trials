extends CharacterBody2D
class_name Player

signal player_death
signal jumped
## with the px/s he fell
signal landed(speed: float)

const GROUP := &"Player"
const KNOCKBACK_FORCE := 100.0

@export var movement_data: PlayerMovementData

var is_dead: bool = false
## nothing kills, pushes or knocks the player back while set
var untouchable := false
var is_attached_to_rope := false:
	set(value):
		if value != is_attached_to_rope:
			rope_changed_at = Engine.get_physics_frames()
		is_attached_to_rope = value
## the tick he last took or let go of a rope
var rope_changed_at := -1
## somebody else moves him, see carry()
var is_carried := false
## the hook key pulls the string in his back, he has no hook
var owns_string := false
var _knockback_velocity := Vector2.ZERO
var _is_in_knockback: bool = false
var _rope_grab_time_left: float = 0.0
var _knockback_tween: Tween

# a level sets these before the player is in the tree
var abilities: PlayerAbilities:
	get:
		return $Abilities
var recall: RecallTrail:
	get:
		return $RecallTrail
var ward: PlayerWard:
	get:
		return $Ward

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var fsm: FSM = $FSM
@onready var camera: PlayerCamera = $Camera2D
@onready var hook: Node2D = $GrapplingHook
@onready var props: PropPusher = $DownwardCast
@onready var ability_visuals: AbilityVisuals = $AbilityVisuals
@onready var jump := PlayerJump.new(self)
@onready var wind := PlayerWind.new(self)
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _grapple_shape: CollisionShape2D = $grappleCollision
@onready var _jump_sound: AudioStreamPlayer2D = $Sounds/JumpSound
@onready var _death_sound: AudioStreamPlayer2D = $Sounds/DeathSound
@onready var _floor_layers := platform_floor_layers
@onready var _wall_layers := platform_wall_layers


func _ready() -> void:
	add_to_group(GROUP)
	fsm.set_host(self)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var wind_push := wind.push(delta)
	move_and_slide()
	platform_floor_layers = _floor_layers
	platform_wall_layers = _wall_layers
	wind.after_move(wind_push)
	jump.after_move(delta)
	_update_rope_grab_buffer(delta)


func teleport(to: Vector2) -> void:
	global_position = to
	if is_node_ready():
		recall.clear()
		jump.forget_wall()
		# else what he stood on carries him once more, however far it went meanwhile
		platform_floor_layers = 0
		platform_wall_layers = 0
	# through the server since a hidden player skips the reset, the camera pans on its own
	RenderingServer.canvas_item_reset_physics_interpolation(get_canvas_item())
	if not is_inside_tree():
		return
	# reset_physics_interpolation() tells nobody while smooth motion is off
	for child in get_children():
		if not child is Camera2D:
			child.propagate_notification(NOTIFICATION_RESET_PHYSICS_INTERPOLATION)


## the standing body, also while the grapple capsule is the one colliding
func body_rect() -> Rect2:
	var size := (_body_shape.shape as RectangleShape2D).size
	return Rect2(_body_shape.global_position - size / 2.0, size)


func use_grapple_shape(on: bool) -> void:
	_body_shape.set_deferred("disabled", on)
	_grapple_shape.set_deferred("disabled", not on)


func knockback(direction: Vector2, force: float = KNOCKBACK_FORCE, should_push_up: bool = false) -> void:
	if is_dead or untouchable:
		return
	if fsm.current_state.state_name not in [&"GRAPPLING", &"SWINGING"]:
		fsm.change_state_to(fsm.states["KNOCKBACK"])
	_is_in_knockback = true
	var push_dir := direction.normalized()
	if is_on_floor() and should_push_up:
		push_dir.y = -0.8
		push_dir = push_dir.normalized()
	_knockback_velocity = push_dir * force
	if _knockback_tween:
		_knockback_tween.kill()
	_knockback_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_knockback_tween.tween_property(self, "_knockback_velocity", Vector2.ZERO, 0.2)
	_knockback_tween.tween_callback(func() -> void: _is_in_knockback = false)


func is_in_knockback() -> bool:
	return _is_in_knockback


func launch(new_velocity: Vector2) -> void:
	_end_knockback()
	jump.launch()
	if is_hooked():
		hook.cleanup_current_hook()
	if fsm.current_state.state_name in [&"SLAM", &"SLAM_LAND"]:
		new_velocity *= movement_data.slam_spring_boost
	velocity = new_velocity
	if fsm.current_state.state_name != &"JUMP":
		fsm.change_state_to(fsm.states["JUMP"])


## somebody else moves him from now on, launch() gives him back
func carry(new_velocity: Vector2) -> void:
	_end_knockback()
	fsm.change_state_to(fsm.states["CARRIED"])
	velocity = new_velocity


func is_hooked() -> bool:
	return hook.hooked


func can_grapple() -> bool:
	return not is_dead and not is_carried and not owns_string and fsm.current_state.state_name not in [&"SWINGING", &"HAULED"]


func wants_to_grab_rope() -> bool:
	if is_dead:
		return false
	if not Input.is_action_just_pressed("attach_rope") and _rope_grab_time_left <= 0.0:
		return false
	return Climbable.find_in_reach(self) != null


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


func play_jump_sound() -> void:
	if not _jump_sound.is_playing():
		_jump_sound.play()


## every death goes through here, the body stops and nothing carries over to the respawn
func die() -> void:
	if is_dead or untouchable:
		return
	fsm.change_state_to_default()
	_end_knockback()
	jump.reset()
	wind.reset()
	camera.stop_leading()
	_rope_grab_time_left = 0.0
	velocity = Vector2.ZERO
	is_dead = true
	if not _death_sound.is_playing():
		_death_sound.play()
	player_death.emit()


## his own wish, it counts also while somebody carries him
func give_up() -> void:
	if is_carried:
		fsm.change_state_to_default()
	die()


func set_untouchable(on: bool) -> void:
	untouchable = on
	_end_knockback()
	jump.reset()
	wind.reset()
	velocity = Vector2.ZERO
	if is_hooked():
		hook.cleanup_current_hook()


func _end_knockback() -> void:
	if _knockback_tween:
		_knockback_tween.kill()
	_is_in_knockback = false
	_knockback_velocity = Vector2.ZERO


func _update_rope_grab_buffer(delta: float) -> void:
	if is_attached_to_rope:
		_rope_grab_time_left = 0.0
	elif Input.is_action_just_pressed("attach_rope"):
		_rope_grab_time_left = movement_data.rope_grab_buffer
	else:
		_rope_grab_time_left = maxf(_rope_grab_time_left - delta, 0.0)


func _on_hazard_detector_area_entered(_area: Area2D) -> void:
	die()
