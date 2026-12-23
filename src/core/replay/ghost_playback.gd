class_name GhostPlayback
extends Node2D

const TINTED_RIG := preload("res://nodes/player/rig/tinted_rig.tscn")
const TINT: Color = Color(0.55, 0.8, 1.0, 0.35)
const MAX_RIG_GAP: float = 0.25
const MAX_RIG_STEPS: int = 4
const BEST := "BestGhost"

var _tape: GhostTape
var _sprite: AnimatedSprite2D
var _rig_group: TintedRig
var _rig: PlayerRig
var _rig_time: float = -1.0
var _rig_last_pos: Vector2 = Vector2.ZERO
var _rig_last_vel: Vector2 = Vector2.ZERO
var _world: GhostWorldPlayback
var _lines: GhostLines
var _manual_time: float = -1.0
var _time_before_tick: float = 0.0


static func show_best_in(level: Node, player: Player) -> void:
	var tape := SavedGhost.tape_for(level.scene_file_path) if GameOptions.ghost_enabled() else null
	if tape == null:
		return
	var ghost := GhostPlayback.new()
	ghost.name = BEST
	level.add_child(ghost)
	ghost.setup(tape, player, level)


func setup(tape: GhostTape, player: Player, level: Node = null) -> void:
	_tape = tape
	z_as_relative = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_remember_level_time()
	get_tree().physics_frame.connect(_remember_level_time)
	if GameOptions.rig_enabled():
		_rig_group = TINTED_RIG.instantiate() as TintedRig
		_rig_group.tint = TINT
		add_child(_rig_group)
		_rig = _rig_group.rig
	else:
		_add_sprite(player.animated_sprite_2d)
	if level != null:
		_world = GhostWorldPlayback.new(level, self, player, tape.paths())
		_add_lines(player, level)
	visible = false


func rig() -> PlayerRig:
	return _rig


func world() -> GhostWorldPlayback:
	return _world


func set_manual_time(t: float) -> void:
	_manual_time = t
	_show(t, 1.0)


func _process(delta: float) -> void:
	if _manual_time < 0.0:
		_show(_shown_level_time(), delta * GhostWorldPlayback.FADE_SPEED)


func _shown_level_time() -> float:
	var now := GameManager.get_level_time()
	if not get_tree().physics_interpolation or now < _time_before_tick:
		return now
	return lerpf(_time_before_tick, now, Engine.get_physics_interpolation_fraction())


func _remember_level_time() -> void:
	_time_before_tick = GameManager.get_level_time()


func _add_sprite(source: AnimatedSprite2D) -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = source.sprite_frames
	_sprite.position = source.position
	_sprite.scale = source.scale
	_sprite.texture_filter = source.texture_filter
	_sprite.modulate = TINT
	add_child(_sprite)


## the figure and its lines only, the copies of the level stay where they belong
func draw_at(z: int) -> void:
	for part: CanvasItem in [_rig_group, _sprite, _lines]:
		if part != null and part.get_parent() == self:
			part.z_index = z


func _add_lines(player: Player, level: Node) -> void:
	_lines = GhostLines.new(player, level)
	if _rig == null:
		_lines.top_level = true
		_lines.modulate = TINT
		add_child(_lines)
		return
	# in front of his body and behind his fists
	_rig.view.add_child(_lines)
	_rig.view.move_child(_lines, 0)


func _show(t: float, fade: float) -> void:
	var part := _tape.part_at(t)
	var at := part.sample_at(t) if part != null else 0.0
	visible = part != null and part.player.is_shown_at(int(at))
	if _world != null:
		_world.show_at(part, at, fade)
	if not visible:
		_rig_time = -1.0
	else:
		global_position = part.player.place_between(at)
	if _rig != null:
		_rig_group.visible = visible
	if _lines != null:
		_lines.show_at(part if visible else null, t)
	if visible and _rig != null:
		_step_rig(part, t)
	elif visible:
		_play_sprite(part, int(at))


func _play_sprite(part: RecordingPart, sample: int) -> void:
	_sprite.flip_h = part.player.is_flipped_at(sample)
	var animation := part.names.name_of(part.player.animation_at(sample))
	if _sprite.sprite_frames.has_animation(animation) and (_sprite.animation != animation or not _sprite.is_playing()):
		_sprite.play(animation)


func _step_rig(part: RecordingPart, t: float) -> void:
	var step := 1.0 / Engine.physics_ticks_per_second
	if _rig_time < 0.0 or t < _rig_time or t - _rig_time > MAX_RIG_GAP \
			or _rig_last_pos.distance_to(global_position) > RecordedTrack.JUMP:
		_rig_time = t
		_move_rig(part, step, true)
	_rig_time = maxf(_rig_time, t - MAX_RIG_STEPS * step)
	while _rig_time + step <= t:
		_rig_time += step
		_move_rig(part, step, false)
	_rig.view.manual_fraction = clampf((t - _rig_time) / step, 0.0, 1.0)


func _move_rig(part: RecordingPart, step: float, fresh: bool) -> void:
	var player := part.player
	var at := part.sample_at(_rig_time)
	var place := player.place_between(at)
	var flip := player.is_flipped_at(int(at))
	if fresh:
		_rig.reset_pose(place, -1.0 if flip else 1.0)
	var figure := player.figure_at(int(at))
	RigStateCodec.apply(_rig.input, figure, place, flip, step, fresh, _rig_last_pos, _rig_last_vel)
	FigureState.apply(_rig.input, figure, place)
	if fresh:
		_rig.input.velocity = player.step_from(int(at)) / part.interval
	_rig_last_pos = place
	_rig_last_vel = _rig.input.velocity
	_rig.step(step)
