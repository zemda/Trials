class_name GhostPlayback
extends Node2D

const RIG_SCENE := preload("res://nodes/player/rig/player_rig.tscn")
const TINT: Color = Color(0.55, 0.8, 1.0, 0.35)
const MAX_LERP_DISTANCE: float = 160.0
const MAX_LERP_GAP: float = 0.25
const MAX_RIG_STEPS: int = 4

var run: GhostRun
var _sprite: AnimatedSprite2D
var _rig_group: CanvasGroup
var _rig: PlayerRig
var _rig_time: float = -1.0
var _rig_last_pos: Vector2 = Vector2.ZERO
var _rig_last_vel: Vector2 = Vector2.ZERO
var _world: GhostWorldPlayback
var _manual_time: float = -1.0
var _time_before_tick: float = 0.0
var _last_live_time: float = 0.0


func setup(ghost_run: GhostRun, player: Player, level: Node = null) -> void:
	if _world != null:
		_world.clear()
		_world = null
	if _sprite != null and is_instance_valid(_sprite):
		_sprite.queue_free()
		_sprite = null
	if _rig != null and is_instance_valid(_rig):
		_rig.queue_free()
		_rig = null
	if _rig_group != null and is_instance_valid(_rig_group):
		_rig_group.queue_free()
		_rig_group = null
	run = ghost_run
	z_index = 0
	z_as_relative = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_remember_level_time()
	if not get_tree().physics_frame.is_connected(_remember_level_time):
		get_tree().physics_frame.connect(_remember_level_time)
	var player_sprite: AnimatedSprite2D = player.get_node_or_null("AnimatedSprite2D")
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "BestRunGhost"
	if player_sprite:
		_sprite.sprite_frames = player_sprite.sprite_frames
		_sprite.position = player_sprite.position
		_sprite.scale = player_sprite.scale
		_sprite.texture_filter = player_sprite.texture_filter
	_sprite.modulate = TINT
	add_child(_sprite)
	if GameOptions.rig_enabled() and run != null and run.has_rig_data():
		_sprite.visible = false
		_rig_group = CanvasGroup.new()
		_rig_group.name = "GhostRigGroup"
		_rig_group.top_level = true
		_rig_group.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_rig_group.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rig_group.z_index = 0
		_rig_group.z_as_relative = false
		_rig_group.self_modulate = TINT
		_rig_group.fit_margin = 6.0
		_rig_group.clear_margin = 6.0
		_rig_group.visible = false
		add_child(_rig_group)
		_rig = RIG_SCENE.instantiate() as PlayerRig
		add_child(_rig)
		_rig.attach_view_to(_rig_group)
	if level != null and run != null and run.world != null and not run.world.tracks.is_empty():
		_world = GhostWorldPlayback.new()
		_world.setup(run.world, level, self)
	_rig_time = -1.0
	_rig_last_pos = Vector2.ZERO
	_rig_last_vel = Vector2.ZERO
	_last_live_time = 0.0
	visible = false


func rig() -> PlayerRig:
	return _rig


func uses_rig() -> bool:
	return _rig != null


func _exit_tree() -> void:
	if _world != null:
		_world.clear()


func get_world_playback() -> GhostWorldPlayback:
	return _world


func _process(_delta: float) -> void:
	var t := _manual_time if _manual_time >= 0.0 else _shown_level_time()
	if _manual_time < 0.0:
		if t < _last_live_time - 0.0001 and _world != null:
			_world.rebuild()
		_last_live_time = t
	apply_time(t)


func _shown_level_time() -> float:
	var now := GameManager.get_level_time()
	if not get_tree().physics_interpolation or now < _time_before_tick:
		return now
	return lerpf(_time_before_tick, now, Engine.get_physics_interpolation_fraction())


func _remember_level_time() -> void:
	_time_before_tick = GameManager.get_level_time()


func set_manual_time(t: float) -> void:
	_manual_time = t
	apply_time(t)


func apply_time(t: float) -> void:
	var n := run.sample_count() if run else 0
	if n == 0 or t > run.times[n - 1]:
		visible = false
		if _rig_group != null:
			_rig_group.visible = false
		_rig_time = -1.0
		if _world != null:
			_world.clear()
		return
	if t < run.times[0]:
		visible = false
		if _rig_group != null:
			_rig_group.visible = false
		_rig_time = -1.0
		if _world != null:
			_world.hide_all()
		return
	var hi := _find_upper(t)
	var lo := maxi(hi - 1, 0)
	var frac := _interp_fraction(t, lo, hi)
	var pos := _lerp_pos(lo, hi, frac)
	global_position = pos
	visible = run.visible_at(lo)
	if _rig != null:
		_rig_group.visible = visible
		if visible:
			_step_rig(t, pos, lo, hi)
		else:
			_rig_time = -1.0
	else:
		_sprite.flip_h = run.flip_at(lo)
		var anim := run.anim_at(lo)
		if anim != "" and _sprite.sprite_frames and _sprite.sprite_frames.has_animation(anim):
			if _sprite.animation != anim or not _sprite.is_playing():
				_sprite.play(anim)
	if _world != null:
		_world.apply(lo, hi, frac)


func _step_rig(t: float, pos: Vector2, lo: int, hi: int) -> void:
	var step_dt := 1.0 / float(Engine.physics_ticks_per_second)
	var jumped := _rig_time < 0.0 or t < _rig_time or t - _rig_time > MAX_LERP_GAP \
			or _rig_last_pos.distance_to(pos) > MAX_LERP_DISTANCE
	if jumped:
		var flip := run.flip_at(lo)
		_rig.reset_pose(pos, -1.0 if flip else 1.0)
		var vel := Vector2.ZERO
		if hi != lo:
			var span := run.times[hi] - run.times[lo]
			if span > 0.0 and span <= MAX_LERP_GAP and run.positions[hi].distance_to(run.positions[lo]) <= MAX_LERP_DISTANCE:
				vel = (run.positions[hi] - run.positions[lo]) / span
		RigStateCodec.apply(_rig.input, run.rig_state_at(lo), pos, flip, step_dt, true, pos, Vector2.ZERO)
		_rig.input.velocity = vel
		_rig.step(step_dt)
		_rig.view.restart()
		_rig.view.capture(_rig.body.pose)
		_rig_last_pos = pos
		_rig_last_vel = vel
		_rig_time = t
		_rig.view.manual_fraction = 1.0
		return
	var steps := int(floor((t - _rig_time) / step_dt))
	if steps > 0:
		if steps > MAX_RIG_STEPS:
			_rig_time = t - float(MAX_RIG_STEPS) * step_dt
			steps = MAX_RIG_STEPS
		for _s in steps:
			_rig_time += step_dt
			var s_hi := _find_upper(_rig_time)
			var s_lo := maxi(s_hi - 1, 0)
			var s_pos := _lerp_pos(s_lo, s_hi, _interp_fraction(_rig_time, s_lo, s_hi))
			var s_flip := run.flip_at(s_lo)
			var fresh := s_pos.distance_to(_rig_last_pos) > MAX_LERP_DISTANCE
			if fresh:
				_rig.reset_pose(s_pos, -1.0 if s_flip else 1.0)
			RigStateCodec.apply(_rig.input, run.rig_state_at(s_lo), s_pos, s_flip, step_dt, fresh, _rig_last_pos, _rig_last_vel)
			_rig_last_pos = s_pos
			_rig_last_vel = _rig.input.velocity
			_rig.step(step_dt)
	_rig.view.manual_fraction = clampf((t - _rig_time) / step_dt, 0.0, 1.0)


func _interp_fraction(t: float, lo: int, hi: int) -> float:
	if hi == lo:
		return 0.0
	var span := run.times[hi] - run.times[lo]
	if span > 0.0 and span <= MAX_LERP_GAP:
		return clampf((t - run.times[lo]) / span, 0.0, 1.0)
	return 0.0


func _lerp_pos(lo: int, hi: int, frac: float) -> Vector2:
	var pos := run.positions[lo]
	if frac > 0.0 and run.positions[hi].distance_to(pos) <= MAX_LERP_DISTANCE:
		return pos.lerp(run.positions[hi], frac)
	return pos


func _find_upper(t: float) -> int:
	var lo := 0
	var hi := run.sample_count() - 1
	while lo < hi:
		var mid := (lo + hi) >> 1
		if run.times[mid] < t:
			lo = mid + 1
		else:
			hi = mid
	return lo
