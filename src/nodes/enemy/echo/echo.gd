class_name Echo
extends AnimatableBody2D

enum State { HIDDEN, FORMING, LIVE, DISSOLVING, GONE }

const EchoRigView := preload("res://nodes/enemy/echo/echo_rig_view.gd")
const BODY_LAYER := 8
const TRAIL := 3
const TRAIL_STEP := 4
const TRAIL_ALPHA: Array[float] = [0.4, 0.22, 0.1]
const TRAIL_TINT := Color(1.0, 0.35, 0.4)
const TRAIL_MIN_GAP := 3.0
const DISSOLVE_TICKS := 24
const KILL_INSET := Vector2(2.0, 3.0)
const FORM_SHAKE := 2.0
const DISSOLVE_RISE := 8.0
const HELD_TINT := Color(0.55, 0.55, 0.6)

var shrine: EchoShrine
var delay_ticks := 0
var start_tick := 0
var appear_tick := 0
var deadly_tick := 0
var tick := -1
var state := State.HIDDEN

var _clock := 0
var _dissolve_from := -1
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _cut := true
var _stepped_on := -1
var _frames: SpriteFrames
var _tape: EchoTape
var _line_points := PackedVector2Array()
var _first_clock := -1
var _dissolving := 0.0
var _shown_ticks := PackedInt32Array()
var _held := false
var _sprite_offset := Vector2.ZERO
var _sprite_scale := Vector2.ONE
var _rig_view: EchoRigView

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _view: Node2D = $View
@onready var _sprite: Sprite2D = $View/Sprite
@onready var _trail: Node2D = $Trail
@onready var _line: Line2D = $Line


func _ready() -> void:
	add_to_group(&"echo")
	add_to_group(&"enemies")
	_sprite.material = _sprite.material.duplicate()
	_sprite_offset = _sprite.position
	_sprite_scale = _sprite.scale
	_trail.draw.connect(_draw_trail)
	_shown_ticks.resize(TRAIL * TRAIL_STEP + 1)
	collision_layer = 0
	_view.visible = false
	_line.visible = false
	if GameOptions.rig_enabled():
		_sprite.visible = false
		_rig_view = EchoRigView.new()
		add_child(_rig_view)
		_rig_view.setup(_shown_ticks.size())


func rig() -> PlayerRig:
	return _rig_view.rig if _rig_view != null else null


func setup(owner_shrine: EchoShrine, index: int, start: int, appear: int, frames: SpriteFrames) -> void:
	shrine = owner_shrine
	delay_ticks = owner_shrine.delay_ticks(index)
	start_tick = start
	appear_tick = mini(appear, start + delay_ticks)
	deadly_tick = appear_tick + roundi(owner_shrine.grace * Engine.physics_ticks_per_second)
	_frames = frames


func is_deadly() -> bool:
	return state == State.LIVE


func is_gone() -> bool:
	return state == State.GONE


func kill_rect() -> Rect2:
	var box := (_shape.shape as RectangleShape2D).get_rect()
	return Rect2(global_position + _shape.position + box.position + KILL_INSET, box.size - KILL_INSET * 2.0)


func step(clock: int, tape: EchoTape) -> void:
	if state == State.GONE:
		return
	_clock = clock
	_tape = tape
	if _held:
		_held = false
		_sprite.self_modulate = Color.WHITE
		if _rig_view != null:
			_rig_view.clear_held()
	var target := maxi(clock - delay_ticks, start_tick)
	var ending := shrine.end_tick >= 0 and target >= shrine.end_tick
	if ending:
		target = shrine.end_tick
	target = mini(target, tape.last_tick)
	if not tape.has(target):
		return
	var pos := tape.position_at(target)
	_cut = tick < 0 or (target != tick and tape.cut_at(target))
	_from = pos if _cut else _to
	_to = pos
	tick = target
	global_position = pos
	_stepped_on = Engine.get_physics_frames()
	if _first_clock < 0:
		_first_clock = clock
	_shown_ticks[clock % _shown_ticks.size()] = target

	if state == State.HIDDEN and clock >= appear_tick:
		state = State.FORMING
	if state == State.FORMING and clock >= deadly_tick:
		state = State.LIVE
	if ending and (state == State.FORMING or state == State.LIVE):
		state = State.DISSOLVING
		_dissolve_from = clock
	elif ending and state == State.HIDDEN:
		vanish()
		return
	if state == State.DISSOLVING and clock - _dissolve_from >= DISSOLVE_TICKS:
		vanish()
		return
	collision_layer = BODY_LAYER if state == State.FORMING or state == State.LIVE else 0
	_apply_pose(tape, target)


func hold() -> void:
	if _held or state == State.GONE:
		return
	_held = true
	_sprite.self_modulate = HELD_TINT
	if _rig_view != null:
		_rig_view.set_held(HELD_TINT)
	_trail.queue_redraw()


func vanish() -> void:
	state = State.GONE
	collision_layer = 0
	_view.visible = false
	_line.visible = false
	if _rig_view != null:
		_rig_view.hide_all()
	_trail.queue_redraw()


func _apply_pose(tape: EchoTape, target: int) -> void:
	_view.visible = state != State.HIDDEN and tape.shown_at(target)
	_line_points = tape.line_at(target)
	_line.visible = _view.visible and _line_points.size() >= 2 and state != State.DISSOLVING
	var flash := 0.0
	var dissolve := 0.0
	var alpha := 1.0
	if state == State.FORMING:
		var progress := float(_clock - appear_tick) / maxi(deadly_tick - appear_tick, 1)
		flash = 1.0 - progress
		alpha = 0.5 + 0.5 * progress
	elif state == State.DISSOLVING:
		_dissolving = float(_clock - _dissolve_from) / DISSOLVE_TICKS
		dissolve = _dissolving
		alpha = 1.0 - maxf(_dissolving - 0.5, 0.0) * 2.0
	if _rig_view != null:
		_rig_view.apply(self, tape, target, _clock, _first_clock, _shown_ticks, _to,
				_view.visible, _cut, _held, _line_points, flash, dissolve, alpha)
		return
	var anim := tape.anim_at(target)
	if _frames != null and _frames.has_animation(anim):
		var frame := mini(tape.frame_at(target), _frames.get_frame_count(anim) - 1)
		_sprite.texture = _frames.get_frame_texture(anim, frame)
	_sprite.flip_h = tape.flip_at(target)
	var look := _sprite.material as ShaderMaterial
	look.set_shader_parameter("flash", flash)
	look.set_shader_parameter("dissolve", dissolve)
	_sprite.modulate.a = alpha
	_trail.queue_redraw()


func _process(_delta: float) -> void:
	if not _view.visible:
		return
	var fraction := 1.0
	if get_tree().physics_interpolation and _stepped_on == Engine.get_physics_frames() and not _cut:
		fraction = Engine.get_physics_interpolation_fraction()
	var shown := _from.lerp(_to, fraction)
	var shake := Vector2.ZERO
	if state == State.FORMING:
		shake.x = FORM_SHAKE * (1.0 if _clock % 4 < 2 else -1.0)
	elif state == State.DISSOLVING:
		shake.y = -DISSOLVE_RISE * _dissolving
	if _rig_view != null:
		_rig_view.present(shake, fraction)
	else:
		_view.global_position = shown + shake
	if _line.visible:
		if shown.is_equal_approx(_to):
			_line.points = _line_points
		else:
			var points := _line_points.duplicate()
			points[0] = shown + (_line_points[0] - _to)
			_line.points = points


func _draw_trail() -> void:
	if _rig_view != null or _tape == null or state != State.LIVE or _frames == null or _held:
		return
	for j in TRAIL:
		var then := _clock - TRAIL_STEP * (j + 1)
		if then < _first_clock:
			continue
		var past := _shown_ticks[then % _shown_ticks.size()]
		if past < start_tick or not _tape.has(past) or not _tape.shown_at(past):
			continue
		var pos := _tape.position_at(past)
		if pos.distance_to(_to) < TRAIL_MIN_GAP * (j + 1):
			continue
		var anim := _tape.anim_at(past)
		if not _frames.has_animation(anim):
			continue
		var texture := _frames.get_frame_texture(anim, mini(_tape.frame_at(past), _frames.get_frame_count(anim) - 1))
		var flip := -1.0 if _tape.flip_at(past) else 1.0
		_trail.draw_set_transform(pos + _sprite_offset, 0.0, Vector2(_sprite_scale.x * flip, _sprite_scale.y))
		_trail.draw_texture(texture, -texture.get_size() / 2.0, Color(TRAIL_TINT, TRAIL_ALPHA[j]))
	_trail.draw_set_transform(Vector2.ZERO)
