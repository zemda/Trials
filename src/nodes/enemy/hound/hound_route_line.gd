class_name HoundRouteLine
extends Node2D
## where it is going to run and jump, and before a bite how far that reaches

const SPACING := 6.0
const LUNGE_SPACING := 4.0
const SHOW_STEPS := 3
const SHOW_LENGTH := 260.0
const SKIP_NEAR := 10.0
const LIFT := 2.0
const HOLD_TICKS := 8
const ALPHA_NEAR := 1.0
const ALPHA_FAR := 0.25
const FADES := 0.8
## a bite is a line of dashes that turns to what kills
const DASH := Vector2(2.0, 1.0)
const LUNGE_ALPHA := Vector2(0.7, 1.0)
const DEADLY := Color(0.361, 0.949, 0.69)

var _hound: Hound
var _dots := PackedVector2Array()
var _tints := PackedColorArray()
var _tone := Color.WHITE
var _hold := 0
var _bites := false
var _from := Vector2.INF
var _length := 0.0


func _ready() -> void:
	_hound = get_parent()
	top_level = true
	global_position = Vector2.ZERO
	z_index = -1
	_tone = MapKit.edge_of(_hound)


func _physics_process(_delta: float) -> void:
	var current := _hound.fsm.current_state
	var bites := current is HoundCrouch
	if bites and _bites and _from == _hound.global_position:
		return
	_bites = bites
	_from = _hound.global_position
	if not _hound.show_route:
		visible = false
		_dots.clear()
		return
	visible = true
	var before := _dots
	var tints := _tints
	_dots = PackedVector2Array()
	_tints = PackedColorArray()
	_length = 0.0
	if bites:
		_lunge_dots()
	elif current is HoundHunt and _hound.hunt.route != null:
		_route_dots(_hound.hunt)
	if _dots.is_empty() and current is HoundHunt and not before.is_empty() and _hold < HOLD_TICKS:
		_hold += 1
		_dots = before
		for tint in tints:
			_tints.append(Color(tint, tint.a * FADES))
		queue_redraw()
		return
	_hold = 0
	if _dots != before or _tints != tints:
		queue_redraw()


func _draw() -> void:
	var foot := Vector2(-1.0, _hound.radius() - LIFT)
	for i in _dots.size():
		draw_rect(Rect2((_dots[i] + foot).floor(), DASH if _bites else Vector2.ONE), _tints[i])


func _route_dots(hunt: HoundHunt) -> void:
	var route := hunt.route
	var at := _hound.global_position
	var shown := 0
	for index in range(hunt.step_index(), route.steps.size()):
		if shown >= SHOW_STEPS or _length >= SHOW_LENGTH:
			return
		var step := route.steps[index]
		var flies := index == hunt.step_index() and hunt.is_launched()
		if step.type == NavStep.Type.WALK:
			_floor_dots(at, step.target)
		else:
			if not flies:
				_floor_dots(at, step.launch_position)
			_arc_dots(step.arc(route.profile), hunt.flight_ticks() if flies else 0)
		at = step.target
		shown += 1
	if shown < SHOW_STEPS:
		_floor_dots(at, route.end_position)


func _floor_dots(from: Vector2, to: Vector2) -> void:
	var distance := absf(to.x - from.x)
	if distance < 0.5:
		return
	var direction := signf(to.x - from.x)
	var start := _length
	var x := ceilf(from.x / SPACING) * SPACING if direction > 0.0 else floorf(from.x / SPACING) * SPACING
	while (x - to.x) * direction <= 0.0:
		var along := start + absf(x - from.x)
		if along > SHOW_LENGTH:
			break
		_add(Vector2(x, to.y), along)
		x += SPACING * direction
	_length = start + distance


func _arc_dots(arc: PackedVector2Array, skip: int) -> void:
	var travelled := 0.0
	var flown := 0.0
	var next_dot := 0.0
	var start := _length
	for i in range(1, arc.size()):
		var piece := arc[i - 1].distance_to(arc[i])
		if i == skip:
			flown = travelled + piece
		while next_dot <= travelled + piece and piece > 0.0:
			if i > skip:
				var along := start + next_dot - flown
				if along > SHOW_LENGTH:
					_length = along
					return
				_add(arc[i - 1].lerp(arc[i], (next_dot - travelled) / piece), along)
			next_dot += SPACING
		travelled += piece
	_length = start + travelled - flown


func _add(point: Vector2, along: float) -> void:
	if point.distance_to(_hound.global_position) < SKIP_NEAR and along < SKIP_NEAR * 2.0:
		return
	_dots.append(point)
	_tints.append(Color(_tone, lerpf(ALPHA_NEAR, ALPHA_FAR, clampf(along / SHOW_LENGTH, 0.0, 1.0))))


func _lunge_dots() -> void:
	var arc := _lunge_arc()
	var next_dot := SKIP_NEAR
	var travelled := 0.0
	for i in range(1, arc.size()):
		var piece := arc[i - 1].distance_to(arc[i])
		while next_dot <= travelled + piece and piece > 0.0:
			_dots.append(arc[i - 1].lerp(arc[i], (next_dot - travelled) / piece))
			next_dot += LUNGE_SPACING
		travelled += piece
	for i in _dots.size():
		var far := float(i + 1) / _dots.size()
		_tints.append(Color(_tone.lerp(DEADLY, far) if _hound.lethal else _tone, lerpf(LUNGE_ALPHA.x, LUNGE_ALPHA.y, far)))


func _lunge_arc() -> PackedVector2Array:
	var profile := _hound.get_movement_profile()
	var flight := JumpTrajectory.simulate(profile, _hound.lunge_velocity(), 8.0, _hound.lunge_ticks(), 0.0)
	var arc := PackedVector2Array()
	var finder := _hound.path_finder()
	var graph := finder.graph_for(profile) if finder != null else null
	var reach := Vector2(_hound.lunge_direction * _hound.radius(), 0.0)
	for offset in flight.positions:
		var point := _hound.global_position + offset
		if graph != null and graph.snapshot.is_blocked(finder.tile_map.local_to_map(finder.tile_map.to_local(point + reach))):
			break
		arc.append(point)
	return arc
