class_name WindZone
extends ForceSource

enum Pattern { CONSTANT, GUST, ALTERNATE }

const TILE: float = 16.0
const BASE_ACCEL: float = 400.0
const GROUND_WALK_DRIFT: float = 0.06
const GROUND_PUSH_FLOOR: float = 500.0
const GROUND_PUSH_GAIN: float = 0.2
const BUILD_UP_SECONDS: float = 0.6
const BUILD_UP_LEVEL: float = 0.3

static var _zones: Array[WindZone] = []

## Size in tiles
@export var size: Vector2i = Vector2i(8, 6)
## Direction the wind blows. Length is ignored.
@export var direction: Vector2 = Vector2.RIGHT
## 1.0 is 400 px/s2. About 2.45 cancels gravity when blowing up.
@export var strength: float = 1.0
@export var pattern: Pattern = Pattern.CONSTANT
## Seconds the gust blows, ramps included
@export var on_time: float = 2.0
## Seconds of calm between gusts
@export var off_time: float = 2.0
## Shifts the cycle in seconds
@export var phase: float = 0.0
## Seconds to swell in and die down inside the on time
@export var ramp: float = 0.4
## Lets strong wind creep a standing player along the ground
@export var push_idle: bool = false

var rect: Rect2 = Rect2()
var dir: Vector2 = Vector2.RIGHT
var _base: int = 0
var _on_ticks: int = 1
var _cycle_ticks: int = 1
var _ramp_ticks: int = 0
var _phase_ticks: int = 0
var _build_ticks: int = 0


static func any() -> bool:
	return not _zones.is_empty()


static func wind_at(point: Vector2, frame: int = -1) -> Vector2:
	if _zones.is_empty():
		return Vector2.ZERO
	if frame < 0:
		frame = Engine.get_physics_frames()
	return sum(_zones, point, frame)


static func sum(zones: Array[WindZone], point: Vector2, frame: int) -> Vector2:
	var total := Vector2.ZERO
	for zone in zones:
		total += zone.force_at(point, frame)
	return total


static func reaching(area: Rect2) -> Array[WindZone]:
	var reached: Array[WindZone] = []
	for zone in _zones:
		if zone.rect.intersects(area):
			reached.append(zone)
	return reached


static func ground_drift(point: Vector2, moving: bool) -> float:
	if _zones.is_empty():
		return 0.0
	var frame := Engine.get_physics_frames()
	var drift := 0.0
	for zone in _zones:
		if not zone.rect.has_point(point):
			continue
		var accel: float = zone.dir.x * zone.strength * BASE_ACCEL * zone.signed_envelope(frame)
		if moving:
			drift += accel * GROUND_WALK_DRIFT
		elif zone.push_idle and absf(accel) > GROUND_PUSH_FLOOR:
			drift += signf(accel) * (absf(accel) - GROUND_PUSH_FLOOR) * GROUND_PUSH_GAIN
	return drift


func force_at(point: Vector2, frame: int) -> Vector2:
	if not rect.has_point(point):
		return Vector2.ZERO
	return dir * (strength * BASE_ACCEL * signed_envelope(frame))


func _enter_tree() -> void:
	super()
	if not _zones.has(self):
		_zones.append(self)


func _exit_tree() -> void:
	super()
	_zones.erase(self)


func _ready() -> void:
	var tps := Engine.physics_ticks_per_second
	dir = direction.normalized() if direction.length() > 0.001 else Vector2.RIGHT
	rect = Rect2(global_position - Vector2(size) * TILE * 0.5, Vector2(size) * TILE)
	_on_ticks = maxi(1, roundi(on_time * tps))
	_cycle_ticks = maxi(1, _on_ticks + roundi(off_time * tps))
	_ramp_ticks = clampi(roundi(ramp * tps), 0, floori(_on_ticks * 0.5))
	_phase_ticks = roundi(phase * tps)
	_build_ticks = mini(roundi(BUILD_UP_SECONDS * tps), _cycle_ticks - _on_ticks)
	_base = Engine.get_physics_frames()
	add_to_group(LevelManager.RESETS)
	var visual := WindZoneVisual.new()
	visual.setup(self)
	add_child(visual)


func reset() -> void:
	_base = Engine.get_physics_frames()


func signed_envelope(frame: int) -> float:
	if pattern == Pattern.CONSTANT:
		return 1.0
	var t := frame - _base + _phase_ticks
	var index := floori(float(t) / _cycle_ticks)
	var local := t - index * _cycle_ticks
	return _level(local, index, 0.0) if local < _on_ticks else 0.0


func look_at_time(t: float) -> Vector2:
	if pattern == Pattern.CONSTANT:
		return Vector2.ONE
	t += _phase_ticks - _base
	var index := floori(t / _cycle_ticks)
	var local := t - index * _cycle_ticks
	if local < _on_ticks:
		return Vector2(_level(local, index, BUILD_UP_LEVEL), 1.0)
	var until := _cycle_ticks - local
	if until > _build_ticks:
		return Vector2.ZERO
	var build := -BUILD_UP_LEVEL if pattern == Pattern.ALTERNATE and posmod(index + 1, 2) == 1 else BUILD_UP_LEVEL
	return Vector2(build, 1.0 - until / _build_ticks)


func _level(local: float, index: int, ramp_floor: float) -> float:
	var level := 1.0
	if _ramp_ticks > 0:
		level = smoothstep(0.0, 1.0, minf(local, _on_ticks - local) / _ramp_ticks)
		if local < _ramp_ticks:
			level = maxf(level, ramp_floor)
	return -level if pattern == Pattern.ALTERNATE and posmod(index, 2) == 1 else level
