class_name GhostPlayback
extends Node2D

const TINT: Color = Color(0.55, 0.8, 1.0, 0.35)
const MAX_LERP_DISTANCE: float = 160.0
const MAX_LERP_GAP: float = 0.25

var run: GhostRun
var _sprite: AnimatedSprite2D
var _manual_time: float = -1.0
var _time_before_tick: float = 0.0


func setup(ghost_run: GhostRun, player: Player) -> void:
	run = ghost_run
	z_index = 0
	z_as_relative = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_remember_level_time()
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
	visible = false


func _process(_delta: float) -> void:
	var t := _manual_time if _manual_time >= 0.0 else _shown_level_time()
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
	if n == 0 or t < run.times[0] or t > run.times[n - 1]:
		visible = false
		return
	var hi := _find_upper(t)
	var lo := maxi(hi - 1, 0)
	var pos := run.positions[lo]
	if hi != lo:
		var span := run.times[hi] - run.times[lo]
		var close := span <= MAX_LERP_GAP and run.positions[hi].distance_to(pos) <= MAX_LERP_DISTANCE
		if close and span > 0.0:
			pos = pos.lerp(run.positions[hi], (t - run.times[lo]) / span)
	global_position = pos
	visible = run.visible_at(lo)
	_sprite.flip_h = run.flip_at(lo)
	var anim := run.anim_at(lo)
	if anim != "" and _sprite.sprite_frames and _sprite.sprite_frames.has_animation(anim):
		if _sprite.animation != anim or not _sprite.is_playing():
			_sprite.play(anim)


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
