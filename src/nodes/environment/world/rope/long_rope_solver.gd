class_name LongRopeSolver
extends RopeSolver

# stiff verlet links blow up once 2 * links * g * step^2 / spacing passes 4, substeps keep it under this
const STEP_STIFFNESS := 0.8
const NEWTON_PASSES := 6
const LINK_TOLERANCE := 0.01
const LINK_SOFTNESS := 0.0001
const RELATIVE_DAMPING := 0.3

var _origin := Vector2.ZERO
var _local := PackedVector2Array()
var _local_previous := PackedVector2Array()
var _substeps := 1
var _last_grip := Vector2.ZERO
var _held_was_taut := false


func _init(rope: Rope, swing: RopeSwing) -> void:
	super(rope, swing)
	_origin = rope.global_position
	for point in points:
		_local.append(point - _origin)
	_local_previous = _local.duplicate()


func start_holding() -> void:
	_last_grip = _swing.grip_position()


func step(delta: float) -> void:
	var stiffness := 2.0 * _count * _gravity.length() * delta * delta / _spacing
	_substeps = maxi(1, ceili(sqrt(stiffness / STEP_STIFFNESS)))
	var sub_delta := delta / _substeps
	var gravity_step := _gravity * sub_delta * sub_delta
	var windy := WindZone.any()
	var damping := pow(_tick_damping(delta), 1.0 / _substeps)

	var chain := PackedInt32Array([0])
	var rests := PackedFloat32Array()
	for link in _links():
		chain.append(int(link.y))
		rests.append(link.z)
	var movable := PackedByteArray()
	for node in chain:
		movable.append(1 if _is_free(node) else 0)
	var start := _local.duplicate()
	var targets := _local.duplicate()
	var anchor := _rope.global_position - _origin
	var held := _held()
	if held and _swing.taut:
		var path := _swing.held_path()
		for i in range(1, _held_links() + 1):
			targets[i] = _along(path, i * _spacing) - _origin
	var grip_to := _swing.grip_position() - _origin if held else Vector2.ZERO
	var grip_from := _last_grip - _origin if held else Vector2.ZERO
	if held and not _swing.taut and _held_was_taut:
		_follow_the_grip((grip_to - grip_from) / _substeps)
	_held_was_taut = held and _swing.taut

	var positions := PackedVector2Array()
	positions.resize(chain.size())
	var velocities := PackedVector2Array()
	velocities.resize(chain.size())
	for sub in _substeps:
		var share := float(sub + 1) / _substeps
		var grip_before := grip_from.lerp(grip_to, float(sub) / _substeps)
		for i in range(1, _local.size()):
			var current := _local[i]
			if _is_free(i):
				_local[i] = current + (current - _local_previous[i]) * damping + gravity_step
				if windy:
					_local[i] += WindZone.wind_at(_origin + current) * sub_delta * sub_delta
			else:
				_local[i] = start[i].lerp(targets[i], share)
			_local_previous[i] = current
		_local[0] = anchor
		_local_previous[0] = anchor
		var grip := grip_from.lerp(grip_to, share)
		for k in chain.size():
			positions[k] = grip if chain[k] < 0 else _local[chain[k]]
		_solve_chain(positions, movable, rests)
		for k in chain.size():
			var node := chain[k]
			if node > 0 and movable[k] == 1:
				_local[node] = positions[k]
			velocities[k] = grip - grip_before if node < 0 else _local[node] - _local_previous[node]
		_damp_relative_motion(chain, movable, velocities)

	_collide(_local, _local_previous, start, _origin)
	var collided := _local.duplicate()
	for k in chain.size():
		positions[k] = grip_to if chain[k] < 0 else _local[chain[k]]
	_solve_chain(positions, movable, rests)
	for k in chain.size():
		if chain[k] > 0 and movable[k] == 1:
			_local[chain[k]] = positions[k]
	_collide(_local, _local_previous, collided, _origin)
	for i in _local.size():
		points[i] = _origin + _local[i]
	if held:
		_last_grip = grip_to + _origin


func nudge(per_tick: PackedVector2Array) -> void:
	wake()
	for i in _local_previous.size():
		_local_previous[i] -= per_tick[i] / _substeps


func _fastest_move() -> float:
	var moved := 0.0
	for i in _local.size():
		moved = maxf(moved, _local[i].distance_to(_local_previous[i]) * _substeps)
	return moved


func _settle() -> void:
	_local_previous = _local.duplicate()


# a straight run between two fixed ends can't take up the swing, so the slack part moves on with the grip
func _follow_the_grip(grip_step: Vector2) -> void:
	var free_length := _swing.free_length()
	for i in range(1, mini(_held_links(), _count) + 1):
		var share := clampf((i * _spacing - _swing.bends.wrapped_length()) / free_length, 0.0, 1.0)
		_local_previous[i] = _local[i] - grip_step * share


func _solve_chain(positions: PackedVector2Array, movable: PackedByteArray, rests: PackedFloat32Array) -> void:
	var start := 0
	while start < positions.size() - 1:
		var end := start + 1
		while end < positions.size() - 1 and movable[end] == 1:
			end += 1
		if end - start > 1 or movable[end] == 1:
			_solve_run(positions, movable, rests, start, end)
		start = end


# exact length projection of one free run, a tridiagonal solve per newton pass
func _solve_run(positions: PackedVector2Array, movable: PackedByteArray, rests: PackedFloat32Array, start: int, end: int) -> void:
	var count := end - start
	var normals := PackedVector2Array()
	normals.resize(count)
	var diagonal := PackedFloat64Array()
	diagonal.resize(count)
	var upper := PackedFloat64Array()
	upper.resize(count)
	var rhs := PackedFloat64Array()
	rhs.resize(count)
	var lambdas := PackedFloat64Array()
	lambdas.resize(count)
	for _pass in NEWTON_PASSES:
		var worst := 0.0
		for k in count:
			var a := start + k
			var span := positions[a + 1] - positions[a]
			var length := span.length()
			normals[k] = span / length if length > 0.0001 else Vector2.ZERO
			rhs[k] = rests[a] - length
			worst = maxf(worst, absf(rhs[k]))
			diagonal[k] = movable[a] + movable[a + 1] + LINK_SOFTNESS
		if worst < LINK_TOLERANCE:
			return
		for k in count - 1:
			upper[k] = -movable[start + k + 1] * normals[k].dot(normals[k + 1])
		upper[count - 1] = 0.0
		for k in range(1, count):
			var factor := upper[k - 1] / diagonal[k - 1]
			diagonal[k] -= factor * upper[k - 1]
			rhs[k] -= factor * rhs[k - 1]
		lambdas[count - 1] = rhs[count - 1] / diagonal[count - 1]
		for k in range(count - 2, -1, -1):
			lambdas[k] = (rhs[k] - upper[k] * lambdas[k + 1]) / diagonal[k]
		for k in count:
			var a := start + k
			var push := normals[k] * lambdas[k]
			if movable[a] == 1:
				positions[a] -= push
			if movable[a + 1] == 1:
				positions[a + 1] += push


# damps motion relative to the neighbours, kills zig-zag jitter but leaves a rigid swing alone
func _damp_relative_motion(chain: PackedInt32Array, movable: PackedByteArray, velocities: PackedVector2Array) -> void:
	var last := chain.size() - 1
	for k in range(1, chain.size()):
		if movable[k] == 0:
			continue
		var target: Vector2
		if k < last:
			target = (velocities[k - 1] + velocities[k + 1]) * 0.5
		elif k >= 2:
			target = velocities[k - 1] * 2.0 - velocities[k - 2]
		else:
			continue
		var node := chain[k]
		_local_previous[node] = _local[node] - velocities[k].lerp(target, RELATIVE_DAMPING)


static func _along(path: PackedVector2Array, distance: float) -> Vector2:
	for i in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		if distance <= length or i == path.size() - 2:
			return path[i] + (path[i + 1] - path[i]).normalized() * distance
		distance -= length
	return path[-1]
