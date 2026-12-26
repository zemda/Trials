class_name LongRopeSolver
extends RopeSolver

const WIND_MARGIN := 32.0

var _origin := Vector2.ZERO
var _local := PackedVector2Array()
var _local_previous := PackedVector2Array()
var _substeps := 1
var _last_grip := Vector2.ZERO
var _held_was_taut := false
var _settling: RopeSettling
var _settling_tick := 0


func _init(rope: Rope, swing: RopeSwing) -> void:
	super(rope, swing)
	_origin = rope.global_position
	for point in points:
		_local.append(point - _origin)
	_local_previous = _local.duplicate()


func settle_ahead(delta: float) -> void:
	_settling = RopeSettling.of(_chain(delta), _local)


func wake() -> void:
	super()
	_settling = null


func start_holding() -> void:
	_settling = null
	_last_grip = _swing.grip_position()


func step(delta: float) -> void:
	var chain := _chain(delta)
	_substeps = chain.substeps
	if WindZone.any():
		chain.catch_wind(_origin, _wind_area())
	var start := _local.duplicate()
	var anchor := _rope.global_position - _origin
	var rest := _resting_tick(chain, anchor)
	var held := _held()
	var grip_to := _swing.grip_position() - _origin if held else Vector2.ZERO
	var grip_from := _last_grip - _origin if held else Vector2.ZERO
	if held and not _swing.taut and _held_was_taut:
		_follow_the_grip((grip_to - grip_from) / _substeps)
	_held_was_taut = held and _swing.taut

	if rest == null:
		var targets := _local.duplicate()
		if held and _swing.taut:
			var path := _swing.held_path()
			for i in range(1, _held_links() + 1):
				targets[i] = _along(path, i * _spacing) - _origin
		chain.swing(_local, _local_previous, start, targets, anchor, grip_from, grip_to)
	else:
		_local = rest.swung.duplicate()
		_local_previous = rest.previous.duplicate()

	if _collide(_local, _local_previous, start, _origin):
		_settling = null
	var collided := _local.duplicate()
	if _settling == null:
		chain.tighten(_local, grip_to)
	else:
		_local = rest.tightened.duplicate()
	if _collide(_local, _local_previous, collided, _origin):
		_settling = null
	for i in _local.size():
		points[i] = _origin + _local[i]
	if held:
		_last_grip = grip_to + _origin


func nudge(per_tick: PackedVector2Array) -> void:
	wake()
	for i in _local_previous.size():
		_local_previous[i] -= per_tick[i] / _substeps


func _fastest_move() -> float:
	return LongRopeChain.fastest_move(_local, _local_previous, _substeps)


func _settle() -> void:
	_local_previous = _local.duplicate()
	_settling = null


func _chain(delta: float) -> LongRopeChain:
	return LongRopeChain.new(_count, _spacing, _gravity, delta, _tick_damping(delta), _links(), _pinned_links())


func _resting_tick(chain: LongRopeChain, anchor: Vector2) -> RopeSettling.Tick:
	if _settling == null:
		return null
	var rest: RopeSettling.Tick = null
	if anchor == Vector2.ZERO and chain.zones.is_empty() and _settling.fits(chain):
		rest = _settling.tick(_settling_tick)
		_settling_tick += 1
	if rest == null:
		_settling = null
	return rest


func _wind_area() -> Rect2:
	var area := Rect2(_origin + _local[0], Vector2.ZERO)
	for point in _local:
		area = area.expand(_origin + point)
	return area.grow(WIND_MARGIN)


# two fixed ends cannot take up the swing, so the slack part moves with the grip
func _follow_the_grip(grip_step: Vector2) -> void:
	var free_length := _swing.free_length()
	for i in range(1, mini(_held_links(), _count) + 1):
		var share := clampf((i * _spacing - _swing.bends.wrapped_length()) / free_length, 0.0, 1.0)
		_local_previous[i] = _local[i] - grip_step * share


static func _along(path: PackedVector2Array, distance: float) -> Vector2:
	for i in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		if distance <= length or i == path.size() - 2:
			return path[i] + (path[i + 1] - path[i]).normalized() * distance
		distance -= length
	return path[-1]
