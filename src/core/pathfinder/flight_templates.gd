class_name FlightTemplates
extends RefCounted

const JUMP_FRACTIONS: Array[float] = [0.5, 0.65, 0.8, 0.9, 1.0]
const JUMP_PENALTY := 0.12
const DROP_PENALTY := 0.06
const FLIGHT_MARGIN := 0.25
const NEAR_LANDING := 5.0
const MAX_DROP_CELLS := 20
const CONTACT_EPSILON := 0.02

var max_rise := 0
var reach := PackedInt32Array()
var farthest := 0

var _profile: MovementProfile
var _dt: float
var _size: Vector2
var _tiles: Rect2i
var _width: int
var _kinds: PackedByteArray
var _start: Vector2
var _inner := Rect2i()

# flights of a slot are _first up to _end, cheapest first
var _first := PackedInt32Array()
var _end := PackedInt32Array()
var _move := PackedByteArray()
var _velocity := PackedVector2Array()
var _ticks := PackedInt32Array()
var _cost := PackedFloat32Array()
var _landing_x := PackedFloat32Array()
var _bounds: Array[Rect2i] = []
# swept cells as index offsets from the start cell
var _cell_first := PackedInt32Array()
var _cell_end := PackedInt32Array()
var _cells := PackedInt32Array()

var _climbs: Array[PackedVector2Array] = []
var _apexes := PackedInt32Array()
var _lands := PackedInt32Array()
var _overhang := 0
var _top := PackedFloat64Array()
var _bottom := PackedFloat64Array()


func _init(profile: MovementProfile, snapshot: TileSnapshot) -> void:
	_profile = profile
	_dt = profile.delta_time()
	_size = snapshot.cell_size
	_tiles = Rect2i(0, 0, snapshot.width, snapshot.height)
	_width = snapshot.width
	_kinds = snapshot.kinds
	_start = Vector2(_size.x * 0.5, _size.y - profile.body_size.y * 0.5)
	_climb()
	_overhang = ceili(profile.body_size.x / _size.x) + 1
	_top.resize(farthest + 1 + _overhang * 2)
	_bottom.resize(_top.size())
	_first.resize(reach.size() * (farthest * 2 + 1))
	_end.resize(_first.size())
	_lands.resize(JUMP_FRACTIONS.size())
	var walks: Dictionary[float, JumpTrajectory] = {}
	for dy in range(-max_rise, MAX_DROP_CELLS + 1):
		for jump in _lands.size():
			_lands[jump] = _landing_tick(jump, dy)
		var middle := (dy + max_rise) * (farthest * 2 + 1) + farthest
		for dx in range(1, reach[dy + max_rise] + 1):
			var flight := _ticks.size()
			_add_flights(dx, dy, 0.0, walks)
			if _ticks.size() == flight:
				_add_flights(dx, dy, -NEAR_LANDING, walks)
			var mirrored := _ticks.size()
			_add_mirrored(flight, mirrored)
			_first[middle + dx] = flight
			_end[middle + dx] = mirrored
			_first[middle - dx] = mirrored
			_end[middle - dx] = _ticks.size()
	var all := Rect2i()
	for box in _bounds:
		all = all.merge(box)
	_inner = Rect2i(-all.position, (_tiles.size + Vector2i.ONE - all.size).max(Vector2i.ZERO))


func add_clear(edges: GraphEdgeWriter, node: int, grid: Vector2i, landings: Array[Vector4i], count: int) -> void:
	var base := grid.y * _width + grid.x
	var inner := _inner.has_point(grid)
	for k in count:
		var landing := landings[k]
		var slot := (landing.y + max_rise) * (farthest * 2 + 1) + farthest + landing.x
		for flight in range(_first[slot], _end[slot]):
			if landing.w & (1 << _move[flight]) == 0 or not (inner or _stays_inside(grid, flight)):
				continue
			var from := _cell_first[flight]
			var blocked := -1
			for i in range(from, _cell_end[flight]):
				if _kinds[base + _cells[i]] != TileSnapshot.Kind.EMPTY:
					blocked = i
					break
			if blocked < 0:
				edges.add(node, landing.z, _move[flight] as NavStep.Type, _cost[flight], _velocity[flight],
						_ticks[flight], _landing_x[flight])
				break
			# what blocks here often blocks from the next cell too
			var cell := _cells[blocked]
			_cells[blocked] = _cells[from]
			_cells[from] = cell


func _stays_inside(grid: Vector2i, flight: int) -> bool:
	var box := _bounds[flight]
	return _tiles.encloses(Rect2i(grid + box.position, box.size))


# height over time does not depend on the distance
func _climb() -> void:
	for fraction in JUMP_FRACTIONS:
		var climb := JumpTrajectory.simulate(_profile, Vector2(0.0, -fraction * _profile.jump_speed), 0.0,
				JumpTrajectory.MAX_TICKS, MAX_DROP_CELLS * _size.y).positions
		var apex := 0
		while apex + 1 < climb.size() and climb[apex + 1].y < climb[apex].y:
			apex += 1
		_climbs.append(climb)
		_apexes.append(apex)
	var full := _climbs.size() - 1
	while max_rise < 32 and _climbs[full][_apexes[full]].y < -(max_rise + 1) * _size.y:
		max_rise += 1
	for dy in range(-max_rise, MAX_DROP_CELLS + 1):
		var distance := _profile.run_speed * _landing_tick(full, dy) * _dt + NEAR_LANDING
		reach.append(ceili(distance / _size.x))
		farthest = maxi(farthest, reach[-1])


func _landing_tick(jump: int, dy: int) -> int:
	var climb := _climbs[jump]
	for tick in range(_apexes[jump] + 1, climb.size()):
		if climb[tick].y >= dy * _size.y:
			return tick if climb[tick - 1].y < dy * _size.y else 0
	return 0


func _add_flights(dx: int, dy: int, short: float, walks: Dictionary[float, JumpTrajectory]) -> void:
	var offset := Vector2(dx * _size.x + short, dy * _size.y)
	var drop := JumpTrajectory.solve(_profile, offset, _size.x * 0.5, walks)
	for jump in _lands.size():
		var tick := _lands[jump]
		if tick == 0:
			continue
		var speed := offset.x / (tick * _dt)
		if speed > _profile.run_speed + 0.001:
			continue
		if drop != null and drop.landing_tick * _dt + DROP_PENALTY <= tick * _dt + JUMP_PENALTY:
			_add_drop(drop, short)
			drop = null
		var launch := Vector2(speed, -JUMP_FRACTIONS[jump] * _profile.jump_speed)
		_sweep(_jump_path(jump, launch, tick, offset.y), 1, _apexes[jump])
		_add(NavStep.Type.JUMP, launch, tick, tick * _dt + JUMP_PENALTY, short)
	if drop != null:
		_add_drop(drop, short)


func _add_drop(drop: JumpTrajectory, short: float) -> void:
	var path := drop.positions
	for tick in path.size():
		path[tick] += _start
	_sweep(path, drop.leave_tick, 0)
	_add(NavStep.Type.DROP, drop.launch_velocity, drop.landing_tick, drop.landing_tick * _dt + DROP_PENALTY, short)


func _jump_path(jump: int, launch: Vector2, tick: int, drop: float) -> PackedVector2Array:
	var path := _climbs[jump].slice(0, tick + 1)
	path[tick].y = drop
	var step := Vector2(launch.x, 0.0) * _dt
	var along := Vector2.ZERO
	for i in tick + 1:
		path[i] = _start + (path[i] + along)
		along += step
	return path


func _add(type: NavStep.Type, launch: Vector2, tick: int, seconds: float, short: float) -> void:
	_move.append(type)
	_velocity.append(launch)
	_ticks.append(tick)
	_cost.append(seconds)
	_landing_x.append(short)
	_cell_first.append(_cells.size())
	var mirrored := PackedInt32Array()
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for i in _top.size():
		if _top[i] == INF:
			continue
		var column := i - _overhang
		var from := floori(_top[i] / _size.y)
		var to := ceili(_bottom[i] / _size.y)
		for row in range(from, to):
			_cells.append(row * _width + column)
			mirrored.append(row * _width - column)
		low = low.min(Vector2i(column, from))
		high = high.max(Vector2i(column + 1, to))
	_cell_end.append(_cells.size())
	_cells.append_array(mirrored)
	_bounds.append(Rect2i(low, high - low))


func _add_mirrored(from: int, to: int) -> void:
	for flight in range(from, to):
		_move.append(_move[flight])
		_velocity.append(Vector2(-_velocity[flight].x, _velocity[flight].y))
		_ticks.append(_ticks[flight])
		_cost.append(_cost[flight])
		_landing_x.append(absf(_landing_x[flight]))
		_cell_first.append(_cell_end[flight])
		_cell_end.append(_cell_end[flight] * 2 - _cell_first[flight])
		var box := _bounds[flight]
		_bounds.append(Rect2i(1 - box.end.x, box.position.y, box.size.x, box.size.y))


func _sweep(path: PackedVector2Array, leave_tick: int, apex: int) -> void:
	_top.fill(INF)
	_bottom.fill(-INF)
	var last := path.size() - 1
	if _profile.shape == MovementProfile.Shape.CIRCLE:
		var radius := _profile.radius()
		_cover_circles(path, 1, leave_tick - 1, 1, radius - CONTACT_EPSILON)
		_roll(path, leave_tick, last - 1, apex, radius + FLIGHT_MARGIN)
		_roll(path, last - 1, last, apex, radius - CONTACT_EPSILON)
	else:
		_slide(path, 0, leave_tick, -CONTACT_EPSILON)
		_slide(path, leave_tick, last - 1, FLIGHT_MARGIN)
		_slide(path, last - 1, last, -CONTACT_EPSILON)


func _slide(path: PackedVector2Array, from: int, to: int, margin: float) -> void:
	var extent := _profile.body_size * 0.5 + Vector2(margin, margin)
	for i in range(from, to):
		var low := path[i].min(path[i + 1]) - extent
		var high := path[i].max(path[i + 1]) + extent
		for column in range(floori(low.x / _size.x) + _overhang, ceili(high.x / _size.x) + _overhang):
			_top[column] = minf(_top[column], low.y)
			_bottom[column] = maxf(_bottom[column], high.y)


# column extremes are at the ends, the apex or over an edge
func _roll(path: PackedVector2Array, from: int, to: int, apex: int, radius: float) -> void:
	if from >= to:
		return
	_cover_circles(path, from, to, to - from, radius)
	var peak := path[clampi(apex, from, to)]
	var column := floori(peak.x / _size.x) + _overhang
	_top[column] = minf(_top[column], peak.y - radius)

	var over := ceili((path[from].x - radius) / _size.x)
	for i in range(from, to):
		var a := path[i]
		var along := path[i + 1] - a
		var lean := radius * along.y / along.length()
		while over * _size.x <= a.x + along.x + lean:
			var x := over * _size.x
			var at := maxf(x - lean - a.x, 0.0)
			var gap := a.x + at - x
			column = over + _overhang - (1 if x <= peak.x else 0)
			_top[column] = minf(_top[column], a.y + at * along.y / along.x - sqrt(radius * radius - gap * gap))
			over += 1
		var under := ceili((a.x - lean) / _size.x)
		while under * _size.x <= a.x + along.x - lean:
			column = under + _overhang - (0 if along.y < 0.0 else 1)
			var at := under * _size.x + lean - a.x
			_bottom[column] = maxf(_bottom[column], a.y + at * along.y / along.x + sqrt(radius * radius - lean * lean))
			under += 1


func _cover_circles(path: PackedVector2Array, from: int, to: int, step: int, radius: float) -> void:
	for tick in range(from, to + 1, step):
		var centre := path[tick]
		for column in range(floori((centre.x - radius) / _size.x), ceili((centre.x + radius) / _size.x)):
			var gap := maxf(maxf(column * _size.x - centre.x, centre.x - (column + 1) * _size.x), 0.0)
			var half := sqrt(radius * radius - gap * gap)
			_top[column + _overhang] = minf(_top[column + _overhang], centre.y - half)
			_bottom[column + _overhang] = maxf(_bottom[column + _overhang], centre.y + half)
