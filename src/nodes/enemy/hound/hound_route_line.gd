class_name HoundRouteLine
extends Node2D
## Dots sit on fixed world spots (floor x grid, arc length from each launch), so a replan that keeps the same steps draws the same dots.

const SPACING := 6.0
const LUNGE_SPACING := 4.0
const SHOW_STEPS := 3
const SHOW_LENGTH := 260.0
const SKIP_NEAR := 10.0
const LIFT := 2.0
const HOLD_TICKS := 8
const ALPHA_NEAR := 0.7
const ALPHA_FAR := 0.1
const LUNGE_ALPHA := 0.95

var hound: Hound
var dots := PackedVector2Array()
var shown_points := PackedVector2Array()
var last_draw_usec := 0
var draw_count := 0

var _alphas := PackedFloat32Array()
var _hold := 0
var _lunge_from := Vector2.INF
var _lunge_launch := Vector2.ZERO
var _lunge_arc := PackedVector2Array()
var _length := 0.0


func setup(parent_hound: Hound) -> void:
	hound = parent_hound
	top_level = true
	global_position = Vector2.ZERO
	z_index = -1


func refresh() -> void:
	if not hound.show_route:
		if visible:
			visible = false
			dots.clear()
			shown_points.clear()
		return
	visible = true
	var state := hound.state_name()
	var fresh_dots := PackedVector2Array()
	var fresh_alphas := PackedFloat32Array()
	var fresh_points := PackedVector2Array()
	_length = 0.0
	if state == &"CROUCH":
		_lunge_dots(fresh_dots, fresh_alphas, fresh_points)
	elif state == &"HUNT" and hound.hunt.route != null:
		_route_dots(hound.hunt, fresh_dots, fresh_alphas, fresh_points)
	if fresh_dots.is_empty() and state == &"HUNT" and not dots.is_empty() and _hold < HOLD_TICKS:
		_hold += 1
		shown_points = PackedVector2Array()
		for i in _alphas.size():
			_alphas[i] *= 0.8
		queue_redraw()
		return
	_hold = 0
	shown_points = fresh_points
	if fresh_dots == dots and fresh_alphas == _alphas:
		return
	dots = fresh_dots
	_alphas = fresh_alphas
	queue_redraw()


func _draw() -> void:
	var started := Time.get_ticks_usec()
	var foot := Vector2(-1.0, hound.radius() - LIFT - 1.0)
	for i in dots.size():
		draw_rect(Rect2((to_local(dots[i]) + foot).floor(), Vector2(2.0, 2.0)), Color(hound.accent, _alphas[i]))
	draw_count += 1
	last_draw_usec = Time.get_ticks_usec() - started


func _route_dots(hunt: HoundHunt, out: PackedVector2Array, alphas: PackedFloat32Array,
		points: PackedVector2Array) -> void:
	var route := hunt.route
	var at := hound.global_position
	points.append(at)
	var shown := 0
	for index in range(hunt._step_index, route.steps.size()):
		if shown >= SHOW_STEPS or _length >= SHOW_LENGTH:
			return
		var step := route.steps[index]
		var current := index == hunt._step_index
		if step.type == NavStep.Type.WALK:
			_floor_dots(at, step.target, out, alphas, points)
			at = step.target
		else:
			if not (current and hunt._launched):
				_floor_dots(at, step.launch_position, out, alphas, points)
			var arc := step.arc(route.profile)
			var skip := hunt._flight_ticks if current and hunt._launched else 0
			_arc_dots(arc, skip, SPACING, out, alphas, points)
			at = step.target
		shown += 1
	if shown < SHOW_STEPS:
		_floor_dots(at, route.end_position, out, alphas, points)


func _floor_dots(from: Vector2, to: Vector2, out: PackedVector2Array, alphas: PackedFloat32Array,
		points: PackedVector2Array) -> void:
	var distance := absf(to.x - from.x)
	if distance < 0.5:
		return
	var direction := signf(to.x - from.x)
	points.append(to)
	var start := _length
	var x := ceilf(from.x / SPACING) * SPACING if direction > 0.0 else floorf(from.x / SPACING) * SPACING
	while (x - to.x) * direction <= 0.0:
		var along := start + absf(x - from.x)
		if along > SHOW_LENGTH:
			break
		_add(Vector2(x, to.y), along, out, alphas, ALPHA_NEAR)
		x += SPACING * direction
	_length = start + distance


func _arc_dots(arc: PackedVector2Array, skip: int, spacing: float, out: PackedVector2Array,
		alphas: PackedFloat32Array, points: PackedVector2Array, alpha_near := ALPHA_NEAR) -> void:
	var travelled := 0.0
	var flown := 0.0
	var next_dot := 0.0
	var start := _length
	for i in range(1, arc.size()):
		var a := arc[i - 1]
		var b := arc[i]
		var piece := a.distance_to(b)
		if i == skip:
			flown = travelled + piece
		if i > skip:
			points.append(b)
		while next_dot <= travelled + piece and piece > 0.0:
			if i > skip:
				var along := start + next_dot - flown
				if along > SHOW_LENGTH:
					_length = along
					return
				_add(a.lerp(b, (next_dot - travelled) / piece), along, out, alphas, alpha_near)
			next_dot += spacing
		travelled += piece
	_length = start + travelled - flown


func _add(point: Vector2, along: float, out: PackedVector2Array, alphas: PackedFloat32Array,
		alpha_near: float) -> void:
	if point.distance_to(hound.global_position) < SKIP_NEAR and along < SKIP_NEAR * 2.0:
		return
	out.append(point)
	alphas.append(lerpf(alpha_near, ALPHA_FAR, clampf(along / SHOW_LENGTH, 0.0, 1.0)))


func _lunge_dots(out: PackedVector2Array, alphas: PackedFloat32Array, points: PackedVector2Array) -> void:
	if _lunge_from != hound.global_position or _lunge_launch != hound.lunge_velocity() or _lunge_arc.is_empty():
		_lunge_from = hound.global_position
		_lunge_launch = hound.lunge_velocity()
		_lunge_arc = lunge_arc()
	points.append_array(_lunge_arc)
	_arc_dots(_lunge_arc, 0, LUNGE_SPACING, out, alphas, PackedVector2Array(), LUNGE_ALPHA)


func lunge_arc() -> PackedVector2Array:
	var profile := hound.get_movement_profile()
	var flight := JumpTrajectory.simulate(profile, hound.lunge_velocity(), 8.0, hound.lunge_ticks(), 0.0)
	var arc := PackedVector2Array()
	var finder := hound._path_finder
	var graph := finder.graph_for(profile) if finder != null else null
	var reach := Vector2(hound.lunge_direction * hound.radius(), 0.0)
	for offset in flight.positions:
		var point := hound.global_position + offset
		if graph != null and graph.snapshot.is_blocked(finder.tile_map.local_to_map(finder.tile_map.to_local(point + reach))):
			break
		arc.append(point)
	return arc
