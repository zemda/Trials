class_name HookCrate
extends CharacterBody2D

const GROUP := &"hook_crates"
const HALF := 16.0
const PLAYER_HALF := 7.0
const GRAVITY := 980.0
const MAX_FALL := 600.0
const AIR_DRAG := 200.0
const LOCK_COLOR := Color(0.75, 0.88, 1.0)
const UNREACHABLE_COLOR := Color(0.6, 0.6, 0.68, 0.55)
const LOCK_TIME := 0.14
const LOCK_GAP := 1.0
const LOCK_SWING := 3.0
const LOCK_SIZE := 4.0
const FALL_MARGIN := 400.0
const PLAYER_GAP := 1.0

## Top speed when the hook reels it in, px/s.
@export_range(20.0, 400.0) var pull_speed: float = 150.0
## How fast it gets up to pull_speed, px/s².
@export_range(100.0, 5000.0) var pull_accel: float = 900.0
## How fast it stops sliding on the ground once nothing pulls, px/s².
@export_range(100.0, 10000.0) var friction: float = 1600.0
## Gap it keeps to the player it is pulled to, px.
@export_range(0.0, 32.0) var stop_gap: float = 3.0

var home := Vector2.ZERO
var pulls := 0

var _hook: Node2D = null
var _player: Player = null
var _aim := HookPoint.Aim.NONE
var _aim_time := 0.0
var _last_pull := 0.0
var _fall_limit := INF
var _on_player := false

@onready var _lock: Node2D = $Lock


func _init() -> void:
	add_to_group("Hookable")
	add_to_group("hook_pullable")
	add_to_group(GROUP)


func _ready() -> void:
	process_physics_priority = -15
	home = global_position
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(_on_player_death)
	var level := get_tree().current_scene
	if level != null and level.get("respawn_height") != null:
		_fall_limit = float(level.get("respawn_height")) + FALL_MARGIN
	_bind_checkpoints.call_deferred()
	set_process(false)


func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(_on_player_death):
		_player.player_death.disconnect(_on_player_death)


func is_pulled() -> bool:
	return _hook != null and is_instance_valid(_hook) and _hook.is_pulling()


func is_resting() -> bool:
	return is_on_floor() and velocity.length() < 1.0 and _hook == null


func hook_attached(hook: Node2D) -> void:
	_hook = hook
	if hook.is_pulling():
		pulls += 1


func hook_released(hook: Node2D) -> void:
	if _hook == hook:
		_hook = null


func return_home() -> void:
	_hook = null
	_last_pull = 0.0
	_on_player = false
	velocity = Vector2.ZERO
	global_position = home
	reset_physics_interpolation()


func take_snapshot() -> void:
	if is_resting():
		home = global_position


func _physics_process(delta: float) -> void:
	if _player != null and _player.is_dead:
		return
	_on_player = _on_player and _player_below()
	velocity.y = 0.0 if _on_player else minf(velocity.y + GRAVITY * delta, MAX_FALL)
	var pull := _pull_direction()
	if pull != 0.0:
		var want := pull * _pull_limit()
		velocity.x = move_toward(velocity.x, want, (pull_accel if absf(want) > absf(velocity.x) else friction) * delta)
	elif is_on_floor() or _on_player:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, AIR_DRAG * delta)
	move_and_slide()
	_lift_off_player()
	if global_position.y > _fall_limit:
		return_home()


## Rests a hair above a player instead of on them, so they can always walk out.
func _lift_off_player() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider() is Player and hit.get_normal().y < -0.5:
			global_position.y -= PLAYER_GAP
			velocity.y = 0.0
			_on_player = true
			return


func _player_below() -> bool:
	var hit := KinematicCollision2D.new()
	return test_move(global_transform, Vector2(0, PLAYER_GAP + 0.5), hit) and hit.get_collider() is Player


func _pull_direction() -> float:
	if not is_pulled():
		_last_pull = 0.0
		return 0.0
	var toward: Vector2 = _hook.pull_point()
	var dx := toward.x - global_position.x
	if _hook.get_bend_count() == 0:
		_last_pull = signf(dx) if absf(dx) > HALF + PLAYER_HALF + stop_gap + 0.5 else 0.0
	elif absf(dx) > HALF or _last_pull == 0.0 or not is_on_floor():
		_last_pull = signf(dx)
	return _last_pull


## Top speed that still lets friction stop it at the gap next to the player.
func _pull_limit() -> float:
	if _hook.get_bend_count() > 0:
		return pull_speed
	var room := absf(_hook.pull_point().x - global_position.x) - (HALF + PLAYER_HALF + stop_gap)
	return minf(pull_speed, sqrt(2.0 * friction * maxf(room, 0.0)))


func _on_player_death() -> void:
	return_home()


func _bind_checkpoints() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("checkpoints"):
		if node.has_signal("checkpoint_activated") and not node.checkpoint_activated.is_connected(_on_checkpoint):
			node.checkpoint_activated.connect(_on_checkpoint)


func _on_checkpoint(_checkpoint: Node) -> void:
	take_snapshot()


func get_aim() -> HookPoint.Aim:
	return _aim


func set_aim(state: HookPoint.Aim, _world_spot := Vector2.ZERO) -> void:
	if state == _aim:
		return
	_aim = state
	_aim_time = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_aim_time += delta
	var shown := _aim != HookPoint.Aim.NONE and _hook == null
	_lock.visible = shown
	if shown:
		var locked := _aim == HookPoint.Aim.LOCKED
		var settle := clampf(_aim_time / LOCK_TIME, 0.0, 1.0)
		var swing := LOCK_SWING * (1.0 - settle) * (1.0 - settle) if locked else 1.0
		_place_lock(roundf(LOCK_GAP + swing))
		_lock.modulate = LOCK_COLOR if locked else UNREACHABLE_COLOR
	elif _aim == HookPoint.Aim.NONE:
		set_process(false)


func _place_lock(gap: float) -> void:
	var near := -HALF - gap - LOCK_SIZE
	var far := HALF + gap
	var corners := _lock.get_children()
	corners[0].position = Vector2(near, near)
	corners[1].position = Vector2(far, near)
	corners[2].position = Vector2(near, far)
	corners[3].position = Vector2(far, far)
