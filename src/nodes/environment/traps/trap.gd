class_name Trap
extends Node2D

const DOT: Texture2D = preload("res://dot.png")
const SHAKE_RANGE: float = 320.0
const PLAYER_CHEST: Vector2 = Vector2(0.0, -13.0)

@export var active: bool = true:
	set(value):
		if value == active:
			return
		active = value
		if is_node_ready():
			_on_active_changed()

var _tick: int = 0
var _player: Player = null
var _lethal: bool = false
var _hazards: Array[Area2D] = []

@onready var fsm: TrapFSM = get_node_or_null("FSM")


func _ready() -> void:
	_player = GameManager.get_player()
	_player.player_death.connect(_on_player_death)
	_collect_hazards(self)
	_setup()
	if fsm != null:
		fsm.host = self
	_apply_pose()
	if not active:
		_on_active_changed()
	_sync_lethal(true)


func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(_on_player_death):
		_player.player_death.disconnect(_on_player_death)


func _physics_process(_delta: float) -> void:
	if not active or _player == null or _player.is_dead:
		_sync_lethal(false)
		return
	_tick += 1
	_step()
	_apply_pose()
	_sync_lethal(false)
	_kill_if_overlapping()


func set_active(value: bool) -> void:
	active = value


func reset() -> void:
	_tick = 0
	_reset_state()
	_apply_pose()
	_sync_lethal(true)


func tick_count() -> int:
	return _tick


func state_ticks() -> int:
	return _state().ticks


func seek_tick(value: int) -> void:
	_tick = value


func _state() -> TrapState:
	return fsm.current_state as TrapState


func _setup() -> void:
	pass


func _step() -> void:
	if fsm != null:
		fsm.tick(get_physics_process_delta_time())


func _apply_pose() -> void:
	pass


func _reset_state() -> void:
	if fsm != null:
		fsm.change_state_to_default()


func _is_lethal() -> bool:
	return true


func is_deadly_to_enemies() -> bool:
	return false


func _on_active_changed() -> void:
	modulate = Color.WHITE if active else Color(1.0, 1.0, 1.0, 0.35)
	if not active:
		_on_deactivated()
	_sync_lethal(true)


func _on_deactivated() -> void:
	pass


func _on_player_death() -> void:
	reset()


func _collect_hazards(node: Node) -> void:
	for child in node.get_children():
		if child is Area2D and child.collision_layer & 4:
			_hazards.append(child)
		_collect_hazards(child)


func _sync_lethal(force: bool) -> void:
	var want := active and _player != null and not _player.is_dead and _is_lethal()
	if want == _lethal and not force:
		return
	_lethal = want
	for hazard in _hazards:
		hazard.set_deferred("monitorable", want)


func _kill_if_overlapping() -> void:
	if not _lethal or _player.is_dead:
		return
	var detector := _player.get_node_or_null("HazardDetector") as Area2D
	if detector == null:
		return
	for hazard in _hazards:
		if detector.overlaps_area(hazard):
			_player.die()
			return


# an enemy's own solid parts, like a ram's back, do not hide the player
func _world_ray_clear(from: Vector2, to: Vector2, mask: int = 1) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	var space := get_world_2d().direct_space_state
	var skipped: Array[RID] = []
	var hit := space.intersect_ray(query)
	while not hit.is_empty() and (hit["collider"] as Node).get_parent() is Enemy:
		skipped.append(hit["rid"])
		query.exclude = skipped
		hit = space.intersect_ray(query)
	return hit.is_empty()


func _shake_near(point: Vector2, strength: float, duration: float) -> void:
	if _player == null or _player.global_position.distance_to(point) > SHAKE_RANGE:
		return
	var camera := _player.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)


func _make_dust(amount: int, lifetime: float, speed: Vector2, direction: Vector2, spread: float, color: Color, extents: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = DOT
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.9
	p.local_coords = false
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.damping_min = speed.y * 1.2
	p.damping_max = speed.y * 2.0
	p.gravity = Vector2(0.0, 40.0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color, color.a))
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	return p


func _burst(p: CPUParticles2D, at: Vector2, rotation_to: float = 0.0) -> void:
	p.global_position = at
	p.rotation = rotation_to
	p.restart()
	p.emitting = true
