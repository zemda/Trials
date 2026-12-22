class_name GhostRope
extends Node2D
## the chain of a recording, stepped by the solver of the live one, which it leaves alone

## after he let go it swings on for so long, then it fades and the live one is left
const LINGER := 2.0
const FADE_TIME := 0.5
const SHAPE_ONLY := preload("res://nodes/environment/world/rope/ghost_rope.tres")

var rope: Rope

var _grip: RecordedGrip
var _swing: RecordedSwing
var _solver: RopeSolver
## the live one moves before the player does, so once more when he takes it and not when he lets go
var _moves_first := false
var _waits := false
var _free_for := 0.0
var _unseen_for := 0.0
var _before := PackedVector2Array()
var _shown := PackedVector2Array()


static func nearest(ropes: Array[Rope], swinging: Dictionary[Rope, GhostRope], hands: Vector2) -> Rope:
	var found: Rope = null
	var best := INF
	for candidate in ropes:
		var distance := INF
		if swinging.has(candidate):
			distance = swinging[candidate]._solver.distance_to(hands)
		else:
			var top := candidate.global_position
			var end := top + Vector2(0.0, candidate.segment_count * candidate.segment_spacing)
			distance = hands.distance_to(Geometry2D.get_closest_point_to_segment(hands, top, end))
		if distance < best:
			best = distance
			found = candidate
	return found


## the one he already hangs on, by the way his arms point
static func hung_from(ropes: Array[Rope], hands: Vector2, up: Vector2) -> Rope:
	var found: Rope = null
	var best := INF
	for candidate in ropes:
		var way := candidate.global_position - hands
		var off := absf(up.cross(way))
		if off < best and up.dot(way) > 0.0 and way.length() < candidate.max_held_length() + candidate.settings.grab_radius:
			best = off
			found = candidate
	return found


func _init(live: Rope, grip: RecordedGrip, player: Player) -> void:
	rope = live
	material = SHAPE_ONLY
	_grip = grip
	_moves_first = player.is_greater_than(rope)
	_swing = RecordedSwing.new(rope, _grip)
	if rope.is_long():
		_solver = LongRopeSolver.new(rope, _swing)
	else:
		_solver = ShortRopeSolver.new(rope, _swing)
	_before = _solver.points.duplicate()
	_shown = _before.duplicate()


func hide_for(seconds: float) -> void:
	_unseen_for = seconds
	visible = false


func take(delta: float) -> void:
	if _moves_first:
		step(delta)
	_waits = true
	modulate.a = 1.0
	_free_for = 0.0
	_swing.take(clampf(_solver.nearest_length(_grip.hands_in(0)), rope.min_held_length(), rope.max_held_length()))
	_solver.start_holding()


func follow(delta: float) -> void:
	_swing.follow(delta)


func let_go() -> void:
	_waits = _moves_first
	_swing.let_go()


func step(delta: float) -> void:
	if _unseen_for > 0.0:
		_unseen_for -= delta
		visible = _unseen_for <= 0.0
	for i in _before.size():
		_before[i] = _solver.points[i]
	if _waits:
		_waits = false
		return
	_solver.step(delta)
	if _swing.is_held():
		return
	_free_for += delta
	if _free_for > LINGER:
		modulate.a = move_toward(modulate.a, 0.0, delta / FADE_TIME)


func is_done() -> bool:
	return modulate.a == 0.0


func show_between(fraction: float) -> void:
	for i in _shown.size():
		_shown[i] = _before[i].lerp(_solver.points[i], fraction)
	queue_redraw()


func _draw() -> void:
	RopePainter.paint(self, _shown, rope.link_texture())
