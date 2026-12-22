class_name Tongue
extends Rope
## once held it reels him up to its mouth, a beat of the heart stops it

signal reeled
signal bit

const WIDTH := 7.0
const SKIN := Color(0.5, 0.5, 0.55)
const SHEEN := Color(0.78, 0.78, 0.82)
const EDGE := Color(0.08, 0.08, 0.1)
const TOOTH := Color(0.92, 0.92, 0.92)
const GUM := Color(0.42, 0.42, 0.46)
const SPIT := Vector2(0.0, 120.0)
const SHIVER := 1.5
## px/s it slides out again when let go
const SLIDE_OUT := 420.0

## the throat above the mouth bites nobody, it only chews and spits him out
@export var toothless := false
## s he hangs before it starts to reel
@export var delay := 0.25
@export_range(0.0, 600.0, 1.0, "suffix:px/s") var reel := 128.0
## how far below the mouth the teeth get him
@export_range(0.0, 64.0, 1.0, "suffix:px") var bite := 16.0

var _held := 0.0
var _bitten := false
var _shown := 0.0
var _heart: Heartbeat


func _ready() -> void:
	super()
	_heart = Heartbeat.of(self)
	_shown = segment_count * segment_spacing
	add_to_group(LevelManager.RESETS)


func _physics_process(delta: float) -> void:
	super(delta)
	if _bitten and is_held():
		_swing.holder.die()
	_bitten = false
	var whole := segment_count * segment_spacing
	var shown := minf(held_length() + bite, whole) if is_held() else move_toward(_shown, whole, SLIDE_OUT * delta)
	if shown != _shown:
		_shown = shown
		queue_redraw()


func reset() -> void:
	_held = 0.0
	_bitten = false
	_shown = segment_count * segment_spacing
	queue_redraw()


func grab(player: Player) -> void:
	_held = 0.0
	super(player)
	queue_redraw()


func min_held_length() -> float:
	return bite


func swing(input_axis: float, _climb_axis: float, delta: float) -> Vector2:
	_held += delta
	var reeling := _held > delay and not _heart.is_tense()
	# the reel is a climb nobody asked for
	var velocity := super(input_axis, -reel / settings.climb_speed if reeling else 0.0, delta)
	if reeling:
		reeled.emit()
	if reeling and held_length() <= bite + 0.5:
		if toothless:
			let_go()
			return SPIT
		# dying here would pull the state from under its own update
		_bitten = true
		bit.emit()
	return velocity


func _draw() -> void:
	var points := _shown_points()
	var line := PackedVector2Array()
	var left := _shown
	var shiver := Vector2(SHIVER * signf(sin(_held * 90.0)), 0.0) if is_held() and _held <= delay else Vector2.ZERO
	for i in points.size():
		var at := to_local(points[i])
		if i > 0:
			var step := at - line[i - 1]
			if step.length() > left:
				line.append(line[i - 1] + step.normalized() * left)
				break
			left -= step.length()
		line.append(at + (shiver if i % 4 == 2 else Vector2.ZERO))
	if line.size() > 1:
		var glow := Color(REACH_GLOW, 0.7 * _reach_glow)
		if _reach_glow > 0.0:
			draw_polyline(line, glow, WIDTH + 5.0)
		draw_polyline(line, EDGE, WIDTH + 2.0)
		draw_polyline(line, SKIN, WIDTH)
		draw_polyline(line, SHEEN, 1.5)
		draw_circle(line[-1], WIDTH * 0.6, SKIN)
	for side: float in [-1.0, 1.0]:
		for place in 2:
			var root := Vector2(side * (6.0 + place * 7.0), -8.0)
			if toothless:
				draw_circle(root + Vector2(0.0, 2.0), 3.0, GUM)
			else:
				draw_colored_polygon(PackedVector2Array([root + Vector2(-3, 0), root + Vector2(3, 0), root + Vector2(0, bite - 1.0)]), TOOTH)
