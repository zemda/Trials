class_name LongRopeChain
extends RefCounted

const STEP_STIFFNESS := 0.8
const NEWTON_PASSES := 6
const LINK_TOLERANCE := 0.01
const LINK_SOFTNESS := 0.0001
const RELATIVE_DAMPING := 0.3

var delta := 0.0
var substeps := 1
var damping := 0.0
var sub_delta := 0.0
var gravity_step := Vector2.ZERO
var zones: Array[WindZone] = []

var _pinned := 0
var _nodes := PackedInt32Array([0])
var _rests := PackedFloat32Array()
var _movable := PackedByteArray()
var _windy := false
var _origin := Vector2.ZERO
var _area := Rect2()
var _frame := 0


func _init(count: int, spacing: float, gravity: Vector2, tick_delta: float, tick_damping: float,
		links: Array[Vector3], pinned: int) -> void:
	delta = tick_delta
	var stiffness := 2.0 * count * gravity.length() * delta * delta / spacing
	substeps = maxi(1, ceili(sqrt(stiffness / STEP_STIFFNESS)))
	sub_delta = delta / substeps
	gravity_step = gravity * sub_delta * sub_delta
	damping = pow(tick_damping, 1.0 / substeps)
	_pinned = pinned
	for link in links:
		_nodes.append(int(link.y))
		_rests.append(link.z)
	for node in _nodes:
		_movable.append(1 if node > pinned else 0)


static func fastest_move(local: PackedVector2Array, previous: PackedVector2Array, steps: int) -> float:
	var moved := 0.0
	for i in local.size():
		moved = maxf(moved, local[i].distance_to(previous[i]) * steps)
	return moved


func catch_wind(origin: Vector2, area: Rect2) -> void:
	_windy = true
	_origin = origin
	_area = area
	_frame = Engine.get_physics_frames()
	zones = WindZone.reaching(area)


# runs on a worker too, no nodes
func swing(local: PackedVector2Array, previous: PackedVector2Array, start: PackedVector2Array,
		targets: PackedVector2Array, anchor: Vector2, grip_from: Vector2, grip_to: Vector2) -> void:
	var positions := PackedVector2Array()
	positions.resize(_nodes.size())
	var velocities := PackedVector2Array()
	velocities.resize(_nodes.size())
	for sub in substeps:
		var share := float(sub + 1) / substeps
		var grip_before := grip_from.lerp(grip_to, float(sub) / substeps)
		for i in range(1, local.size()):
			var current := local[i]
			if i > _pinned:
				local[i] = current + (current - previous[i]) * damping + gravity_step
				if _windy:
					var at := _origin + current
					var wind := WindZone.sum(zones, at, _frame) if _area.has_point(at) else WindZone.wind_at(at, _frame)
					local[i] += wind * sub_delta * sub_delta
			else:
				local[i] = start[i].lerp(targets[i], share)
			previous[i] = current
		local[0] = anchor
		previous[0] = anchor
		var grip := grip_from.lerp(grip_to, share)
		for k in _nodes.size():
			positions[k] = grip if _nodes[k] < 0 else local[_nodes[k]]
		_solve_chain(positions)
		for k in _nodes.size():
			var node := _nodes[k]
			if node > 0 and _movable[k] == 1:
				local[node] = positions[k]
			velocities[k] = grip - grip_before if node < 0 else local[node] - previous[node]
		_damp_relative_motion(local, previous, velocities)


func tighten(local: PackedVector2Array, grip: Vector2) -> void:
	var positions := PackedVector2Array()
	positions.resize(_nodes.size())
	for k in _nodes.size():
		positions[k] = grip if _nodes[k] < 0 else local[_nodes[k]]
	_solve_chain(positions)
	for k in _nodes.size():
		if _nodes[k] > 0 and _movable[k] == 1:
			local[_nodes[k]] = positions[k]


func _solve_chain(positions: PackedVector2Array) -> void:
	var start := 0
	while start < positions.size() - 1:
		var end := start + 1
		while end < positions.size() - 1 and _movable[end] == 1:
			end += 1
		if end - start > 1 or _movable[end] == 1:
			_solve_run(positions, start, end)
		start = end


func _solve_run(positions: PackedVector2Array, start: int, end: int) -> void:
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
			rhs[k] = _rests[a] - length
			worst = maxf(worst, absf(rhs[k]))
			diagonal[k] = _movable[a] + _movable[a + 1] + LINK_SOFTNESS
		if worst < LINK_TOLERANCE:
			return
		for k in count - 1:
			upper[k] = -_movable[start + k + 1] * normals[k].dot(normals[k + 1])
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
			if _movable[a] == 1:
				positions[a] -= push
			if _movable[a + 1] == 1:
				positions[a + 1] += push


func _damp_relative_motion(local: PackedVector2Array, previous: PackedVector2Array, velocities: PackedVector2Array) -> void:
	var last := _nodes.size() - 1
	for k in range(1, _nodes.size()):
		if _movable[k] == 0:
			continue
		var target: Vector2
		if k < last:
			target = (velocities[k - 1] + velocities[k + 1]) * 0.5
		elif k >= 2:
			target = velocities[k - 1] * 2.0 - velocities[k - 2]
		else:
			continue
		var node := _nodes[k]
		previous[node] = local[node] - velocities[k].lerp(target, RELATIVE_DAMPING)
