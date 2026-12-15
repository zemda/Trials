class_name WindZone
extends Area2D

enum Pattern { CONSTANT, GUST, ALTERNATE }

const TILE: float = 16.0
const BASE_ACCEL: float = 400.0
const GROUND_WALK_DRIFT: float = 0.06
const GROUND_PUSH_FLOOR: float = 500.0
const GROUND_PUSH_GAIN: float = 0.2
const BUILD_UP_SECONDS: float = 0.6
const BUILD_UP_LEVEL: float = 0.25
const MAX_STREAKS: int = 160
const FLOW_BASE_SPEED: float = 50.0
const FLOW_SPEED_PER_STRENGTH: float = 90.0

static var _zones: Array[WindZone] = []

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
var _streaks: PackedFloat32Array = PackedFloat32Array()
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
	var level := _signed_envelope(frame)
	if pattern == Pattern.CONSTANT or _build_ticks <= 0:
		return level
	var t := frame - _base + _phase_ticks
	var index := floori(float(t) / _cycle_ticks)
	var local := t - index * _cycle_ticks
	var until := _cycle_ticks - local
	if local < _on_ticks or until > _build_ticks:
		return level
	var build := BUILD_UP_LEVEL * (1.0 - float(until) / _build_ticks)
	if pattern == Pattern.ALTERNATE and posmod(index + 1, 2) == 1:
		build = -build
	return maxf(level, build) if build > 0.0 else minf(level, build)


func _seed_streaks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x), roundi(global_position.y))) + size.x * 31 + size.y
	var count := clampi(roundi(size.x * size.y * 0.5), 12, MAX_STREAKS)
	_streaks.resize(count * 3)
	for i in count:
		_streaks[i * 3] = rng.randf()
		_streaks[i * 3 + 1] = rng.randf()
		_streaks[i * 3 + 2] = rng.randf_range(0.7, 1.3)


func _process(delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not view.intersects(_rect.grow(24.0)):
		return
	var level := absf(level_at(Engine.get_physics_frames())) * strength
	_flow += delta * (FLOW_BASE_SPEED + FLOW_SPEED_PER_STRENGTH * minf(level, 2.5)) * (1.0 if level > 0.01 else 0.0)
	queue_redraw()


func _draw() -> void:
	var level := level_at(Engine.get_physics_frames())
	var magnitude := absf(level) * strength
	var local_rect := Rect2(_rect.position - global_position, _rect.size)
	var edge_alpha := 0.22 + 0.16 * minf(magnitude, 1.5)
	_draw_border(local_rect, Color(1, 1, 1, edge_alpha))
	if magnitude < 0.02:
		return
	var flow_dir := _dir * signf(level)
	var side := flow_dir.orthogonal()
	var extent := absf(flow_dir.x) * local_rect.size.x + absf(flow_dir.y) * local_rect.size.y
	var width := absf(side.x) * local_rect.size.x + absf(side.y) * local_rect.size.y
	var center := local_rect.get_center()
	var length := 5.0 + 6.0 * minf(magnitude, 2.5)
	var count := floori(_streaks.size() / 3.0)
	var active := count * clampf(magnitude / 1.5, 0.15, 1.0)
	var growth := clampf(magnitude * 1.5, 0.0, 1.0)
	for i in count:
		if i >= active:
			break
		var lane := _streaks[i * 3]
		var offset := _streaks[i * 3 + 1]
		var pace := _streaks[i * 3 + 2]
		var along := fposmod(offset + _flow * pace / maxf(extent, 1.0), 1.0)
		var head := center + flow_dir * ((along - 0.5) * extent) + side * ((lane - 0.5) * width)
		var tail := head - flow_dir * length * pace
		if not (local_rect.has_point(head) and local_rect.has_point(tail)):
			continue
		var fade := sin(along * PI)
		var color := Color(0.85, 0.95, 1.0, clampf(fade * 1.6, 0.0, 1.0) * (0.45 + 0.55 * growth))
		draw_line(tail.round(), head.round(), color, 1.0)
		draw_rect(Rect2(head.round() - Vector2(0.5, 0.5), Vector2.ONE), Color(1, 1, 1, color.a))


func _draw_border(rect: Rect2, color: Color) -> void:
	var a := rect.position
	var b := rect.position + Vector2(rect.size.x, 0)
	var c := rect.end
	var d := rect.position + Vector2(0, rect.size.y)
	draw_dashed_line(a, b, color, 1.0, 2.0, false)
	draw_dashed_line(b, c, color, 1.0, 2.0, false)
	draw_dashed_line(c, d, color, 1.0, 2.0, false)
	draw_dashed_line(d, a, color, 1.0, 2.0, false)
