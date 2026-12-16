class_name WindZone
extends Area2D

enum Pattern { CONSTANT, GUST, ALTERNATE }

const TILE: float = 16.0
const BASE_ACCEL: float = 400.0
const GROUND_WALK_DRIFT: float = 0.06
const GROUND_PUSH_FLOOR: float = 500.0
const GROUND_PUSH_GAIN: float = 0.2
const BUILD_UP_SECONDS: float = 0.6
const BUILD_UP_LEVEL: float = 0.3
const MAX_STREAKS: int = 160
const FLOW_BASE_SPEED: float = 50.0
const FLOW_SPEED_PER_STRENGTH: float = 90.0
const EDGE_FADE: float = 24.0
const FRONT_BAND: float = 40.0
const STREAK_COLOR := Color(0.85, 0.95, 1.0)
const FADE_STEPS: int = 16
const LEAF := preload("res://assets/sprites/world/wind/wind_leaf.svg")
const LEAF_SIZE: float = 9.0
const LEAF_FRAMES: int = 4
const LEAF_SPEED: float = 0.55

static var _zones: Array[WindZone] = []
static var _shades: PackedColorArray = PackedColorArray()

## Size in tiles.
@export var size: Vector2i = Vector2i(8, 6)
## Direction the wind blows. Length is ignored.
@export var direction: Vector2 = Vector2.RIGHT
## 1.0 is 400 px/s2. About 2.45 cancels gravity when blowing up.
@export var strength: float = 1.0
@export var pattern: Pattern = Pattern.CONSTANT
## Seconds the gust blows, ramps included.
@export var on_time: float = 2.0
## Seconds of calm between gusts.
@export var off_time: float = 2.0
## Shifts the cycle in seconds.
@export var phase: float = 0.0
## Seconds to swell in and die down inside the on time.
@export var ramp: float = 0.4
## Lets strong wind creep a standing player along the ground.
@export var push_idle: bool = false

var _rect: Rect2 = Rect2()
var _dir: Vector2 = Vector2.RIGHT
var _base: int = 0
var _on_ticks: int = 1
var _cycle_ticks: int = 1
var _ramp_ticks: int = 0
var _phase_ticks: int = 0
var _build_ticks: int = 0
var _flow: float = 0.0
var _drift: float = 0.0
var _clock: float = 0.0
var _spin: float = 0.0
var _sway: float = 0.0
var _look: Vector2 = Vector2.ZERO
var _streaks: PackedFloat32Array = PackedFloat32Array()
var _leaves: PackedFloat32Array = PackedFloat32Array()
var _points: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _player: Player = null


static func any() -> bool:
	return not _zones.is_empty()


static func wind_at(point: Vector2, frame: int = -1) -> Vector2:
	if _zones.is_empty():
		return Vector2.ZERO
	if frame < 0:
		frame = Engine.get_physics_frames()
	var total := Vector2.ZERO
	for zone in _zones:
		if zone._rect.has_point(point):
			total += zone._dir * (zone.strength * BASE_ACCEL * zone._signed_envelope(frame))
	return total


static func ground_drift(point: Vector2, moving: bool) -> float:
	if _zones.is_empty():
		return 0.0
	var frame := Engine.get_physics_frames()
	var drift := 0.0
	for zone in _zones:
		if not zone._rect.has_point(point):
			continue
		var accel: float = zone._dir.x * zone.strength * BASE_ACCEL * zone._signed_envelope(frame)
		if moving:
			drift += accel * GROUND_WALK_DRIFT
		elif zone.push_idle and absf(accel) > GROUND_PUSH_FLOOR:
			drift += signf(accel) * (absf(accel) - GROUND_PUSH_FLOOR) * GROUND_PUSH_GAIN
	return drift


func _enter_tree() -> void:
	if not _zones.has(self):
		_zones.append(self)


func _exit_tree() -> void:
	_zones.erase(self)
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(_restart_cycle):
		_player.player_death.disconnect(_restart_cycle)
	_player = null


func _ready() -> void:
	var tps := Engine.physics_ticks_per_second
	_dir = direction.normalized() if direction.length() > 0.001 else Vector2.RIGHT
	_rect = Rect2(global_position - Vector2(size) * TILE * 0.5, Vector2(size) * TILE)
	_on_ticks = maxi(1, roundi(on_time * tps))
	_cycle_ticks = maxi(1, _on_ticks + roundi(off_time * tps))
	_ramp_ticks = clampi(roundi(ramp * tps), 0, floori(_on_ticks * 0.5))
	_phase_ticks = roundi(phase * tps)
	_build_ticks = mini(roundi(BUILD_UP_SECONDS * tps), _cycle_ticks - _on_ticks)
	_base = Engine.get_physics_frames()
	_seed_streaks()
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(_restart_cycle)
	set_process(true)


func _restart_cycle() -> void:
	_base = Engine.get_physics_frames()


func _signed_envelope(frame: int) -> float:
	if pattern == Pattern.CONSTANT:
		return 1.0
	var t := frame - _base + _phase_ticks
	var index := floori(float(t) / _cycle_ticks)
	var local := t - index * _cycle_ticks
	if local >= _on_ticks:
		return 0.0
	var level := 1.0
	if _ramp_ticks > 0:
		level = smoothstep(0.0, 1.0, float(mini(local, _on_ticks - local)) / _ramp_ticks)
	if pattern == Pattern.ALTERNATE and posmod(index, 2) == 1:
		return -level
	return level


func level_at(frame: int) -> float:
	return _look_at(float(frame)).x


func _look_at(t: float) -> Vector2:
	if pattern == Pattern.CONSTANT:
		return Vector2.ONE
	t += _phase_ticks - _base
	var index := floori(t / _cycle_ticks)
	var local := t - index * _cycle_ticks
	if local < _on_ticks:
		var level := 1.0
		if _ramp_ticks > 0:
			level = smoothstep(0.0, 1.0, minf(local, _on_ticks - local) / _ramp_ticks)
			if local < _ramp_ticks:
				level = maxf(level, BUILD_UP_LEVEL)
		if pattern == Pattern.ALTERNATE and posmod(index, 2) == 1:
			level = -level
		return Vector2(level, 1.0)
	var until := _cycle_ticks - local
	if until > _build_ticks:
		return Vector2.ZERO
	var build := BUILD_UP_LEVEL
	if pattern == Pattern.ALTERNATE and posmod(index + 1, 2) == 1:
		build = -build
	return Vector2(build, 1.0 - until / _build_ticks)


func _seed_streaks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x), roundi(global_position.y))) + size.x * 31 + size.y
	var count := clampi(roundi(size.x * size.y * 0.4), 12, MAX_STREAKS)
	_streaks.resize(count * 3)
	for i in count:
		_streaks[i * 3] = rng.randf()
		_streaks[i * 3 + 1] = rng.randf()
		_streaks[i * 3 + 2] = rng.randf_range(0.7, 1.3)
	_points.resize(count * 4)
	_colors.resize(count * 2)
	if _shades.is_empty():
		for step in FADE_STEPS + 1:
			var alpha := float(step) / FADE_STEPS
			_shades.append(Color(STREAK_COLOR, alpha * 0.3))
			_shades.append(Color(1.0, 1.0, 1.0, alpha))
	var leaves := clampi(roundi(size.x * size.y / 24.0), 2, 8)
	_leaves.resize(leaves * 4)
	for i in leaves:
		_leaves[i * 4] = 0.1 + 0.8 * (i + rng.randf_range(0.2, 0.8)) / leaves
		_leaves[i * 4 + 1] = fposmod(i * 0.618 + rng.randf() * 0.2, 1.0)
		_leaves[i * 4 + 2] = rng.randf_range(0.8, 1.2)
		_leaves[i * 4 + 3] = rng.randf() * TAU


func _process(delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not view.intersects(_rect.grow(24.0)):
		return
	_look = _look_at(Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction())
	var magnitude := minf(absf(_look.x) * strength, 2.5)
	var speed := (FLOW_BASE_SPEED + FLOW_SPEED_PER_STRENGTH * magnitude) if magnitude > 0.01 else 0.0
	_flow += delta * speed
	_drift += delta * speed * LEAF_SPEED * signf(_look.x)
	_clock += delta
	_spin += delta * (2.0 + 5.0 * minf(magnitude, 1.5))
	_sway += delta * (1.3 + minf(magnitude, 1.5))
	queue_redraw()


func _draw() -> void:
	var magnitude := absf(_look.x) * strength
	var local_rect := Rect2(_rect.position - global_position, _rect.size)
	var center := local_rect.get_center()
	var flow_dir := _dir * (signf(_look.x) if magnitude > 0.02 else 1.0)
	var side := flow_dir.orthogonal()
	var extent := absf(flow_dir.x) * local_rect.size.x + absf(flow_dir.y) * local_rect.size.y
	var width := absf(side.x) * local_rect.size.x + absf(side.y) * local_rect.size.y
	_draw_leaves(magnitude, center, extent, width)
	if magnitude < 0.02:
		return
	var count := floori(_streaks.size() / 3.0)
	var active := count * clampf(magnitude / 1.5, 0.25, 1.0)
	var length := 8.0 + 8.0 * minf(magnitude, 2.0)
	var strong := 0.55 + 0.45 * clampf(magnitude * 1.5, 0.0, 1.0)
	var front := _look.y * extent
	var sweeping := front < extent
	var scroll := _flow / maxf(extent, 1.0)
	var edge_gain := strong / EDGE_FADE
	var offset := center - flow_dir * (extent * 0.5) - side * (width * 0.5)
	var pixel := Vector2(0.5, 0.5)
	var neck := flow_dir * 3.0
	var n := 0
	for i in count:
		if i >= active and not sweeping:
			break
		var j := i * 3
		var pace := _streaks[j + 2]
		var along := fposmod(_streaks[j + 1] + scroll * pace, 1.0) * extent
		if along > front:
			continue
		var fade := (along if along < extent - along else extent - along) * edge_gain
		if fade > strong:
			fade = strong
		if sweeping:
			var wave := clampf(1.0 - (front - along) / FRONT_BAND, 0.0, 1.0)
			fade = fade * wave if i >= active else minf(fade * (1.0 + wave), 1.0)
		var shade := int(fade * FADE_STEPS + 0.5) * 2
		if shade == 0:
			continue
		var reach := length * pace
		if reach > along:
			reach = along
		var back := flow_dir * reach
		var head := (offset + flow_dir * along + side * (_streaks[j] * width)).floor() + pixel
		var tip := head - neck if reach > 4.0 else head - back * 0.5
		var k := n * 4
		_points[k] = head - back
		_points[k + 1] = tip
		_points[k + 2] = tip
		_points[k + 3] = head
		k = n * 2
		_colors[k] = _shades[shade]
		_colors[k + 1] = _shades[shade + 1]
		n += 1
	if n > 0:
		draw_multiline_colors(_points.slice(0, n * 4), _colors.slice(0, n * 2), 1.0)


func _draw_leaves(magnitude: float, center: Vector2, extent: float, width: float) -> void:
	var side := _dir.orthogonal()
	var count := floori(_leaves.size() / 4.0)
	var gust := clampf(magnitude, 0.0, 1.5)
	var half := Vector2.ONE * LEAF_SIZE * 0.5
	for i in count:
		var pace := _leaves[i * 4 + 2]
		var wobble := _leaves[i * 4 + 3]
		var along := fposmod(_leaves[i * 4 + 1] + _drift * pace / maxf(extent, 1.0), 1.0) * extent
		var fade := clampf(minf(along, extent - along) / EDGE_FADE, 0.0, 1.0)
		if fade < 0.05:
			continue
		var sway := sin(_sway * pace + wobble) * (2.0 + 2.0 * gust)
		var pos := center + _dir * (along - extent * 0.5) + side * ((_leaves[i * 4] - 0.5) * width + sway)
		pos.y += sin(_clock * 0.9 + wobble * 2.0) * 2.0 * (1.0 - minf(gust, 1.0))
		var frame := posmod(floori(_spin * pace + wobble), LEAF_FRAMES)
		draw_texture_rect_region(LEAF, Rect2((pos - half).round(), half * 2.0), Rect2(frame * LEAF_SIZE, 0.0, LEAF_SIZE, LEAF_SIZE), Color(1.0, 1.0, 1.0, fade * (0.6 + 0.4 * minf(gust, 1.0))))
