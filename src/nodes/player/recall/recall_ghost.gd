class_name RecallGhost
extends Node2D
## the afterimage that trails the player and shows where recall will land

const KIT_KEY: StringName = &"recall_mark"
const TINTED_RIG := preload("res://nodes/player/rig/tinted_rig.tscn")
const MARK: Texture2D = preload("res://assets/sprites/player/abilities/recall_mark.svg")
const TINT := Color(0.62, 0.55, 1.0, 0.5)
const MARK_OFFSET := Vector2(0.0, -2.0)
const PULSE_TICKS := 90
const PULSE_DEPTH := 0.25

var _trail: RecallTrail
var _rig: PlayerRig
var _group: TintedRig
var _sprite: Sprite2D
var _mark := Sprite2D.new()
var _last_pos := Vector2.ZERO
var _last_vel := Vector2.ZERO
var _shown := false


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	_trail = get_parent()
	_mark.texture = MapKit.texture_for(self, KIT_KEY, MARK)
	_mark.self_modulate = TINT
	_mark.visible = false
	add_child(_mark)
	if GameOptions.rig_enabled():
		_group = TINTED_RIG.instantiate()
		_group.tint = TINT
		add_child(_group)
		_rig = _group.rig
	else:
		_sprite = Sprite2D.new()
		_sprite.self_modulate = TINT
		_sprite.visible = false
		add_child(_sprite)
	_trail.sampled.connect(_refresh)


func landing() -> Vector2:
	return _mark.global_position - MARK_OFFSET


func _refresh() -> void:
	var show_now := _trail.is_full() and _trail.charged
	if not show_now:
		_shown = false
		_mark.visible = false
		_set_visible(false)
		return
	var tick := _trail.past_tick()
	var pos := _trail.tape.position_at(tick)
	var flip := _trail.tape.flip_at(tick)
	var pulse := 1.0 - PULSE_DEPTH * (0.5 + 0.5 * sin(TAU * tick / PULSE_TICKS))
	_mark.global_position = pos + MARK_OFFSET
	_mark.visible = true
	_mark.self_modulate.a = TINT.a * pulse
	_set_visible(true)
	if _rig != null:
		_group.self_modulate.a = TINT.a * pulse
		_step_rig(tick, pos, flip)
	else:
		_show_sprite(tick, pos, flip)
	_shown = true


func _step_rig(tick: int, pos: Vector2, flip: bool) -> void:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var fresh := not _shown
	if fresh:
		_rig.reset_pose(pos, -1.0 if flip else 1.0)
	var figure := _trail.tape.rig_state_at(tick)
	RigStateCodec.apply(_rig.input, figure, pos, flip, dt, fresh, _last_pos, _last_vel,
			_trail.tape.line_at(tick))
	FigureState.apply(_rig.input, figure, pos)
	_last_pos = pos
	_last_vel = _rig.input.velocity
	_rig.step(dt)


func _show_sprite(tick: int, pos: Vector2, flip: bool) -> void:
	var frames := _trail.sampler.frames
	var anim := _trail.tape.anim_at(tick)
	if frames != null and frames.has_animation(anim):
		_sprite.texture = frames.get_frame_texture(anim, mini(_trail.tape.frame_at(tick), frames.get_frame_count(anim) - 1))
	_sprite.flip_h = flip
	_sprite.global_position = pos + Vector2(0.0, -16.0)


func _set_visible(on: bool) -> void:
	if _group != null:
		_group.visible = on
	if _sprite != null:
		_sprite.visible = on
