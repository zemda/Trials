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
## horizontal reach in cells for each dy from -max_rise to MAX_DROP_CELLS, at index dy + max_rise
var reach := PackedInt32Array()

var _profile: MovementProfile
var _snapshot: TileSnapshot
var _templates: Dictionary[int, Array] = {}
var _vertical_ticks: Dictionary[Vector2, int] = {}


class Template:
	var dx: int
	var dy: int
	var move: NavStep.Type
	var velocity: Vector2
	var ticks: int
	var cost: float
	var landing_x: float
	var flight: JumpTrajectory
	var swept := false
	var relative: Array[Vector2i] = []
	var cells := PackedInt32Array()
	var min_cell := Vector2i.ZERO
	var max_cell := Vector2i.ZERO


func _init(profile: MovementProfile, snapshot: TileSnapshot) -> void:
	_profile = profile
	_snapshot = snapshot
	_compute_reach()


func farthest_reach() -> int:
	var far := 0
	for cells in reach:
		far = maxi(far, cells)
	return far


func _compute_reach() -> void:
	var size := _snapshot.cell_size
	max_rise = 0
	while max_rise < 32:
		var flight := JumpTrajectory.simulate(_profile, Vector2(0.0, -_profile.jump_speed), 0.0,
				JumpTrajectory.MAX_TICKS, -(max_rise + 1) * size.y)
		if flight.landing_tick <= 0:
			break
		max_rise += 1
	reach.resize(max_rise + MAX_DROP_CELLS + 1)
	for i in reach.size():
		var dy := i - max_rise
		var flight := JumpTrajectory.simulate(_profile, Vector2(0.0, -_profile.jump_speed), 0.0,
				JumpTrajectory.MAX_TICKS, dy * size.y)
		var ticks := maxi(flight.landing_tick, 0)
		var distance := _profile.run_speed * ticks * _profile.delta_time() + NEAR_LANDING
		reach[i] = ceili(distance / size.x)


func is_clear(grid: Vector2i, template: Template) -> bool:
	if not template.swept:
		_sweep(template)
	if grid.x + template.min_cell.x < 0 or grid.y + template.min_cell.y < 0 \
			or grid.x + template.max_cell.x >= _snapshot.width or grid.y + template.max_cell.y >= _snapshot.height:
		return false
	var kinds := _snapshot.kinds
	var base := grid.y * _snapshot.width + grid.x
	for offset in template.cells:
		if kinds[base + offset] != TileSnapshot.Kind.EMPTY:
			return false
	return true


## cheapest first
func templates_for(dx: int, dy: int) -> Array:
	var key := _template_key(dx, dy)
	if _templates.has(key):
		return _templates[key]
	var size := _snapshot.cell_size
	var direction := signf(dx)
	var speeds: Array[float] = []
	if dy > 0:
		speeds.append(0.0)
	for fraction in JUMP_FRACTIONS:
		speeds.append(fraction * _profile.jump_speed)

	var list: Array[Template] = []
	var dt := _profile.delta_time()
	for landing_x: float in [0.0, -direction * NEAR_LANDING]:
		var offset := Vector2(dx * size.x + landing_x, dy * size.y)
		for speed in speeds:
			var flight: JumpTrajectory = null
			var velocity: Vector2
			var ticks: int
			if speed == 0.0:
				flight = JumpTrajectory.solve(_profile, offset, size.x * 0.5)
				if flight == null:
					continue
				velocity = flight.launch_velocity
				ticks = flight.landing_tick
			else:
				ticks = _jump_landing_tick(speed, dy)
				if ticks <= 0:
					continue
				var horizontal := absf(offset.x) / (ticks * dt)
				if horizontal > _profile.run_speed + 0.001:
					continue
				velocity = Vector2(direction * horizontal, -speed)
			var template := Template.new()
			template.dx = dx
			template.dy = dy
			template.move = NavStep.Type.DROP if speed == 0.0 else NavStep.Type.JUMP
			template.velocity = velocity
			template.ticks = ticks
			template.cost = ticks * dt + (DROP_PENALTY if speed == 0.0 else JUMP_PENALTY)
			template.landing_x = landing_x
			template.flight = flight
			list.append(template)
		if not list.is_empty():
			break
	list.sort_custom(func(a: Template, b: Template) -> bool: return a.cost < b.cost)
	_templates[key] = list
	return list


func _jump_landing_tick(speed: float, dy: int) -> int:
	var key := Vector2(speed, dy)
	if not _vertical_ticks.has(key):
		var flight := JumpTrajectory.simulate(_profile, Vector2(0.0, -speed), 0.0, JumpTrajectory.MAX_TICKS,
				dy * _snapshot.cell_size.y)
		_vertical_ticks[key] = flight.landing_tick
	return _vertical_ticks[key]


static func _template_key(dx: int, dy: int) -> int:
	return (dy + 512) * 1024 + dx + 512


func _sweep(template: Template) -> void:
	template.swept = true
	var mirror := _mirror_of(template)
	if mirror != null:
		for cell in mirror.relative:
			_add_swept_cell(template, Vector2i(-cell.x, cell.y))
		template.flight = null
		return
	var flight := template.flight
	template.flight = null
	var size := _snapshot.cell_size
	if flight == null:
		flight = JumpTrajectory.simulate(_profile, template.velocity, size.x * 0.5, template.ticks + 1,
				template.dy * size.y + 0.0)
		if flight.landing_tick != template.ticks:
			# the model disagrees with itself, a cell under the start makes the arc unusable
			_add_swept_cell(template, Vector2i(0, 1))
			return
	var start := Vector2(size.x * 0.5, size.y - _profile.body_size.y * 0.5)
	var half := _profile.body_size * 0.5
	var radius := _profile.radius()
	var circle := _profile.shape == MovementProfile.Shape.CIRCLE
	var on_floor_until := flight.leave_tick if flight.launch_velocity.y >= 0.0 else 1
	var last := flight.positions.size() - 1
	var seen: Dictionary[int, bool] = {}

	for tick in range(1, last + 1):
		var b := start + flight.positions[tick]
		var touching := tick <= on_floor_until or tick == last
		var rolling := circle and tick <= on_floor_until
		var a := b if rolling else start + flight.positions[tick - 1]
		var margin := (radius if circle else 0.0) + (-CONTACT_EPSILON if touching else FLIGHT_MARGIN)
		var extent := Vector2(margin, margin) if circle else half + Vector2(margin, margin)
		var low := a.min(b) - extent
		var high := a.max(b) + extent
		for row in range(floori(low.y / size.y), floori(high.y / size.y) + 1):
			for column in range(floori(low.x / size.x), floori(high.x / size.x) + 1):
				var key := row * 4096 + column
				if seen.has(key):
					continue
				var cell_min := Vector2(column * size.x, row * size.y)
				var cell_max := cell_min + size
				var hit: bool
				if circle:
					hit = _segment_rect_distance(a, b, cell_min, cell_max) < margin
				else:
					hit = high.x - cell_min.x > 0.0 and cell_max.x - low.x > 0.0 \
							and high.y - cell_min.y > 0.0 and cell_max.y - low.y > 0.0
				if not hit:
					continue
				seen[key] = true
				_add_swept_cell(template, Vector2i(column, row))


func _mirror_of(template: Template) -> Template:
	var key := _template_key(-template.dx, template.dy)
	if not _templates.has(key):
		return null
	for other: Template in _templates[key]:
		if other.swept and other.flight == null and other.move == template.move \
				and is_equal_approx(other.velocity.y, template.velocity.y) \
				and is_equal_approx(other.landing_x, -template.landing_x) and not other.relative.is_empty():
			return other
	return null


func _add_swept_cell(template: Template, cell: Vector2i) -> void:
	if template.relative.is_empty():
		template.min_cell = cell
		template.max_cell = cell
	template.relative.append(cell)
	template.cells.append(cell.y * _snapshot.width + cell.x)
	template.min_cell = template.min_cell.min(cell)
	template.max_cell = template.max_cell.max(cell)


static func _segment_rect_distance(a: Vector2, b: Vector2, rect_min: Vector2, rect_max: Vector2) -> float:
	var best := minf(_point_rect_distance(a, rect_min, rect_max), _point_rect_distance(b, rect_min, rect_max))
	if best == 0.0:
		return 0.0
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	if absf(d.x) > 0.000001:
		var ta := (rect_min.x - a.x) / d.x
		var tb := (rect_max.x - a.x) / d.x
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	elif a.x < rect_min.x or a.x > rect_max.x:
		t1 = -1.0
	if absf(d.y) > 0.000001:
		var ta := (rect_min.y - a.y) / d.y
		var tb := (rect_max.y - a.y) / d.y
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	elif a.y < rect_min.y or a.y > rect_max.y:
		t1 = -1.0
	if t0 <= t1:
		return 0.0
	best = minf(best, _point_segment_distance(rect_min, a, b))
	best = minf(best, _point_segment_distance(rect_max, a, b))
	best = minf(best, _point_segment_distance(Vector2(rect_max.x, rect_min.y), a, b))
	return minf(best, _point_segment_distance(Vector2(rect_min.x, rect_max.y), a, b))


static func _point_rect_distance(point: Vector2, rect_min: Vector2, rect_max: Vector2) -> float:
	var dx := maxf(maxf(rect_min.x - point.x, 0.0), point.x - rect_max.x)
	var dy := maxf(maxf(rect_min.y - point.y, 0.0), point.y - rect_max.y)
	return sqrt(dx * dx + dy * dy)


static func _point_segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var d := b - a
	var length_squared := d.length_squared()
	if length_squared <= 0.0:
		return point.distance_to(a)
	var t := clampf((point - a).dot(d) / length_squared, 0.0, 1.0)
	return point.distance_to(a + d * t)
