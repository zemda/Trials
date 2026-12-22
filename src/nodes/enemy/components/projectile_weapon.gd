class_name ProjectileWeapon
extends RefCounted

const RANGE: float = 200.0
const WINDUP_CANCEL_RANGE: float = 1.25
const PLAN_RETRY_SECONDS: float = 0.1

var shot_shape: Shape2D
var shot_mask: int = 0
var shot_gravity: float = 0.0
var base_arc: float = 0.0

var _host: Enemy
var _lead := LeadSolver.new()
var _since_shot: float = INF
var _winding_up: bool = false
var _windup_left: float = 0.0
var _next_plan_frame: int = 0
var _planned_arc: float = 0.0
var _cue: WindupCue


func _init(host: Enemy) -> void:
	_host = host


func update(delta: float) -> void:
	if _winding_up:
		_update_windup(delta)
	_since_shot += delta


func is_loaded() -> bool:
	return _since_shot >= _host._shoot_cooldown


func rearm() -> void:
	_since_shot = INF
	_next_plan_frame = 0


func is_winding_up() -> bool:
	return _winding_up


## share of the windup that is over
func windup_progress() -> float:
	return 1.0 - _windup_left / _host.shoot_windup if _winding_up else 0.0


## seconds until the shot it winds up for
func windup_left() -> float:
	return _windup_left if _winding_up else 0.0


## share of the cooldown that is over
func cooldown_progress() -> float:
	return minf(_since_shot / _host._shoot_cooldown, 1.0)


func can_fire() -> bool:
	var player := _host.get_player()
	if not is_loaded() or _host.projectile_scene == null or player == null:
		return false
	return _host.global_position.distance_to(player.global_position) <= RANGE and _host.vision.sees_player


func try_fire() -> void:
	if _winding_up or not can_fire() or Engine.get_physics_frames() < _next_plan_frame:
		return
	var plan := plan_shot()
	if plan.is_empty():
		_hold_fire()
	elif _host.shoot_windup <= 0.0:
		fire(plan.target, plan.arc)
	else:
		_planned_arc = plan.arc
		_start_windup()


func fire(target: Vector2, arc: float = -1.0) -> void:
	if not is_loaded() or _host.projectile_scene == null:
		return
	var projectile: Projectile = _host.projectile_scene.instantiate()
	var tree := _host.get_tree()
	if tree.current_scene != null:
		tree.current_scene.add_child(projectile)
	else:
		_host.get_parent().add_child(projectile)
	projectile.global_position = _host.global_position
	projectile.reset_physics_interpolation()
	projectile.launch(target, _host.global_position, arc)
	_since_shot = 0.0


## the target and arc of a shot that reaches the player along the projectile's own path, or empty
func plan_shot() -> Dictionary:
	var player := _host.get_player()
	if _host.projectile_scene == null or player == null:
		return {}
	_load_traits(player)
	var hanging := _host.is_hanging()
	var space := _host.get_world_2d().direct_space_state
	var tick := 1.0 / Engine.physics_ticks_per_second
	for arc in ShotPlanner.arcs(1.0 if hanging else base_arc, hanging):
		var target := lead_target(player, arc)
		var ticks := Projectile.flight_ticks(_host.global_position, target, arc, shot_gravity, tick)
		if ticks > ShotPlanner.MAX_TICKS:
			continue
		var velocity := Projectile.launch_velocity(_host.global_position, target, arc, shot_gravity, tick)
		var points := ShotPlanner.path(space, shot_shape, shot_mask, _host.global_position, velocity, ticks,
				shot_gravity, tick, -1, SwitchTarget.see_through_bodies(_host.get_tree()))
		if ShotPlanner.arrives(points, target):
			return {"target": target, "arc": arc}
	return {}


## the speed the shot it winds up for will leave with, if he goes on like this
func expected_launch() -> Vector2:
	var player := _host.get_player()
	if player == null or not _winding_up:
		return Vector2.ZERO
	var from := _host.global_position
	var target := player.global_position + LeadSolver.CHEST_OFFSET + player.velocity * _windup_left
	var tick := 1.0 / Engine.physics_ticks_per_second
	target.x += player.velocity.x * Projectile.flight_ticks(from, target, _planned_arc, shot_gravity, tick) * tick * _host.aim_lead
	return Projectile.launch_velocity(from, target, _planned_arc, shot_gravity, tick)


func lead_target(player: Player, arc: float) -> Vector2:
	_load_traits(player)
	return _lead.target(_host.global_position, player, _host.aim_lead, arc, shot_gravity, shot_mask,
			_host.get_world_2d().direct_space_state, 1.0 / Engine.physics_ticks_per_second)


func cancel_windup() -> void:
	if not _winding_up:
		return
	_winding_up = false
	if _cue != null:
		_cue.end()


func _load_traits(player: Player) -> void:
	if shot_shape != null:
		return
	var probe: Projectile = _host.projectile_scene.instantiate()
	shot_shape = probe.get_node("CollisionShape2D").shape
	shot_mask = probe.collision_mask & ~player.collision_layer
	shot_gravity = probe.gravity
	base_arc = probe.arc
	probe.free()


func _hold_fire() -> void:
	_next_plan_frame = Engine.get_physics_frames() + ceili(PLAN_RETRY_SECONDS * Engine.physics_ticks_per_second)


func _start_windup() -> void:
	_winding_up = true
	_windup_left = _host.shoot_windup
	# a body that warns by itself has no sprite
	if _host.sprite == null:
		return
	if _cue == null:
		_cue = WindupCue.new()
		_host.add_child(_cue)
	_cue.begin(_host.sprite)
	_show_windup(0.0)


func _update_windup(delta: float) -> void:
	var player := _host.get_player()
	var out_of_reach := player == null or not _host.vision.sees_player \
			or _host.global_position.distance_to(player.global_position) > RANGE * WINDUP_CANCEL_RANGE
	if out_of_reach or not is_loaded():
		cancel_windup()
		return
	_windup_left -= delta
	if _windup_left > 0.0:
		_show_windup(windup_progress())
		return
	cancel_windup()
	var plan := plan_shot()
	if plan.is_empty():
		_hold_fire()
	else:
		fire(plan.target, plan.arc)


func _show_windup(progress: float) -> void:
	if _cue == null:
		return
	var player := _host.get_player()
	var toward := (player.global_position - _host.global_position).normalized() if player != null else Vector2.ZERO
	_cue.show_progress(progress, toward)
