class_name ShortRopeSolver
extends RopeSolver

var _previous := PackedVector2Array()
var _solved_from := PackedByteArray()
var _solved := PackedVector2Array()


func _init(rope: Rope, swing: RopeSwing) -> void:
	super(rope, swing)
	_previous = points.duplicate()


func step(delta: float) -> void:
	var anchor := _rope.global_position
	var gravity_step := _gravity * delta * delta
	var damping := _tick_damping(delta)
	var windy := WindZone.any()
	var before := points.duplicate()
	for i in range(1, points.size()):
		var current := points[i]
		points[i] = current + (current - _previous[i]) * damping + gravity_step
		if windy:
			points[i] += WindZone.wind_at(current) * delta * delta
		_previous[i] = current
	points[0] = anchor
	_previous[0] = anchor

	var held_links := _held_links()
	if _held() and _swing.taut:
		var direction := (_swing.hands_at() - anchor).normalized()
		for i in range(1, held_links + 1):
			points[i] = anchor + direction * (i * _spacing)

	_collide(points, _previous, before, Vector2.ZERO)
	if _held():
		_solve(held_links)
		return
	# at rest the input repeats to the bit
	var input := points.to_byte_array()
	if input == _solved_from:
		points = _solved.duplicate()
		return
	_solve(held_links)
	_solved_from = input
	_solved = points.duplicate()


func nudge(per_tick: PackedVector2Array) -> void:
	wake()
	for i in _previous.size():
		_previous[i] -= per_tick[i]


func _fastest_move() -> float:
	var moved := 0.0
	for i in points.size():
		moved = maxf(moved, points[i].distance_to(_previous[i]))
	return moved


func _settle() -> void:
	_previous = points.duplicate()


func _solve(held_links: int) -> void:
	var links := _links()
	for _iteration in _rope.settings.solver_iterations:
		_solve_links(links)
	_straighten_free_end(held_links)


func _solve_links(links: Array[Vector3]) -> void:
	var pinned := _pinned_links()
	for link in links:
		var a := int(link.x)
		var b := int(link.y)
		var free_a := a > pinned
		var free_b := b > pinned
		if not free_a and not free_b:
			continue
		var span := _node_position(b) - _node_position(a)
		var length := span.length()
		if length < 0.0001:
			continue
		var correction := span * ((length - link.z) / length)
		if free_a and free_b:
			points[a] += correction * 0.5
			points[b] -= correction * 0.5
		elif free_a:
			points[a] += correction
		else:
			points[b] -= correction


func _straighten_free_end(held_links: int) -> void:
	var previous := points[0]
	var start := 1
	if _held():
		previous = _swing.grip_position()
		start = held_links + 1
	for i in range(start, points.size()):
		var rest := _spacing
		if _held() and i == held_links + 1:
			rest = (held_links + 1) * _spacing - _swing.held_length
		var span := points[i] - previous
		if span.length() > 0.0001:
			points[i] = previous + span.normalized() * rest
		previous = points[i]
