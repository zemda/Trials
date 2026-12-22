class_name WindZoneVisual
extends Node2D

const MAX_STREAKS: int = 160
const FLOW_BASE_SPEED: float = 50.0
const FLOW_SPEED_PER_STRENGTH: float = 90.0
const POKE: float = 4.0
const EDGE_MIN: float = 8.0
const EDGE_MAX: float = 26.0
const MIN_TRAVEL: float = 40.0
const LIFE_IN: float = 0.15
const LIFE_OUT: float = 0.5
const DASH_SHARE: float = 0.7
const STREAK_STRIDE: int = 6
const SEGMENTS: int = 4
const WAVE_K: float = TAU / 56.0
const WAVE_SPEED: float = 2.2
const SEGMENT_REACH: PackedFloat32Array = [1.0, 0.66, 0.33, 0.0, 0.0]
const HASH_MASK: int = 0xFFFFFFFFFFFF
const FRONT_BAND: float = 40.0
const STREAK_COLOR := Color(0.85, 0.95, 1.0)
const FADE_STEPS: int = 16
const LEAF := preload("res://assets/sprites/world/wind/wind_leaf.svg")
const KIT_KEY := &"wind_leaf"
const LEAF_SIZE: float = 9.0
const LEAF_FRAMES: int = 4
const LEAF_SPEED: float = 0.55

static var _shades: PackedColorArray = PackedColorArray()

var _zone: WindZone = null
var _leaf: Texture2D = LEAF
var _flow: float = 0.0
var _drift: float = 0.0
var _clock: float = 0.0
var _guide_ticks: float = 0.0
var _spin: float = 0.0
var _sway: float = 0.0
var _look: Vector2 = Vector2.ZERO
var _streaks: PackedFloat32Array = PackedFloat32Array()
var _leaves: PackedFloat32Array = PackedFloat32Array()
var _points: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()


func setup(zone: WindZone) -> void:
	_zone = zone
	visibility_layer = PlayShapes.SHADOWLESS


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_leaf = MapKit.texture_for(self, KIT_KEY, LEAF)
	_seed()


func _seed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(_zone.global_position.x), roundi(_zone.global_position.y))) + _zone.size.x * 31 + _zone.size.y
	var count := clampi(roundi(_zone.size.x * _zone.size.y * 0.4), 12, MAX_STREAKS)
	_streaks.resize(count * STREAK_STRIDE)
	for i in count:
		var j := i * STREAK_STRIDE
		var dash := rng.randf() < DASH_SHARE
		_streaks[j] = rng.randf_range(0.7, 1.3)
		_streaks[j + 1] = rng.randf_range(0.25, 0.6)
		_streaks[j + 2] = rng.randf() * 16.0
		_streaks[j + 3] = rng.randf_range(8.0, 14.0) if dash else rng.randf_range(26.0, 38.0)
		_streaks[j + 4] = 1.0 if dash else 0.45
		_streaks[j + 5] = rng.randf()
	if _shades.is_empty():
		for step in FADE_STEPS + 1:
			var alpha := float(step) / FADE_STEPS
			_shades.append(Color(STREAK_COLOR, alpha * 0.3))
			_shades.append(Color(1.0, 1.0, 1.0, alpha))
	var leaves := clampi(roundi(_zone.size.x * _zone.size.y / 24.0), 2, 8)
	_leaves.resize(leaves * 4)
	for i in leaves:
		_leaves[i * 4] = rng.randf_range(0.8, 1.2)
		_leaves[i * 4 + 1] = rng.randf_range(0.4, 0.7)
		_leaves[i * 4 + 2] = rng.randf() * 16.0
		_leaves[i * 4 + 3] = rng.randf() * TAU


static func _scatter(index: int, cycle: int) -> int:
	var x := (index * 73856093 + cycle * 19349663 + 1) & HASH_MASK
	x = ((x ^ (x >> 15)) * 0x2C1B3C6D) & HASH_MASK
	x = ((x ^ (x >> 12)) * 0x297A2D39) & HASH_MASK
	return x ^ (x >> 15)


static func _byte(bits: int, slot: int) -> float:
	return float((bits >> (slot * 8)) & 255) / 255.0


static func _soft(inside: float, margin: float) -> float:
	var t := clampf((inside + POKE) / margin, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _life(t: float) -> float:
	return clampf(minf(t / LIFE_IN, (1.0 - t) / LIFE_OUT), 0.0, 1.0)


func _process(delta: float) -> void:
	var paused := get_tree().paused
	if paused and not get_tree().has_group(GuidePlayback.GROUP):
		return
	if paused:
		_guide_ticks += delta * Engine.physics_ticks_per_second
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not view.intersects(_zone.rect.grow(24.0)):
		return
	_look = _zone.look_at_time(Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction() + _guide_ticks)
	var magnitude := minf(absf(_look.x) * _zone.strength, 2.5)
	var speed := (FLOW_BASE_SPEED + FLOW_SPEED_PER_STRENGTH * magnitude) if magnitude > 0.01 else 0.0
	_flow += delta * speed
	_drift += delta * speed * LEAF_SPEED * signf(_look.x)
	_clock += delta
	_spin += delta * (2.0 + 5.0 * minf(magnitude, 1.5))
	_sway += delta * (1.3 + minf(magnitude, 1.5))
	queue_redraw()


func _draw() -> void:
	var magnitude := absf(_look.x) * _zone.strength
	var local_rect := Rect2(_zone.rect.position - _zone.global_position, _zone.rect.size)
	var center := local_rect.get_center()
	var flow_dir := _zone.dir * (signf(_look.x) if magnitude > 0.02 else 1.0)
	var side := flow_dir.orthogonal()
	var extent := absf(flow_dir.x) * local_rect.size.x + absf(flow_dir.y) * local_rect.size.y
	var width := absf(side.x) * local_rect.size.x + absf(side.y) * local_rect.size.y
	_draw_leaves(magnitude, center, extent, width)
	if magnitude < 0.02:
		return
	var count := floori(_streaks.size() / float(STREAK_STRIDE))
	var active := count * clampf(magnitude / 1.5, 0.25, 1.0)
	var strong := 0.55 + 0.45 * clampf(magnitude * 1.5, 0.0, 1.0)
	var longer := 1.0 + 0.4 * minf(magnitude, 2.0)
	var amplitude := 1.0 + 1.3 * minf(magnitude, 1.5)
	var front := _look.y * extent
	var sweeping := front < extent
	var origin := center - flow_dir * (extent * 0.5) - side * (width * 0.5)
	var pixel := Vector2(0.5, 0.5)
	_points.resize(count * SEGMENTS * 2)
	_colors.resize(count * SEGMENTS)
	var n := 0
	for i in count:
		if i >= active and not sweeping:
			break
		var j := i * STREAK_STRIDE
		var pace := _streaks[j]
		var travel := clampf(_streaks[j + 1] * extent, MIN_TRAVEL, maxf(extent, 1.0))
		var u := _streaks[j + 2] + _flow * pace / travel
		var cycle := floori(u)
		var t := u - cycle
		var bits := _scatter(i, cycle)
		var along := lerpf(-POKE, maxf(extent - travel, 0.0) + POKE, _byte(bits, 0)) + t * travel
		var across := (_byte(bits, 1) + _byte(bits, 2)) * 0.5 * (width + 2.0 * POKE) - POKE
		var fade := _life(t) * _soft(minf(along, extent - along), lerpf(EDGE_MIN, EDGE_MAX, _byte(bits, 3)))
		fade = minf(fade, _soft(minf(across, width - across), lerpf(EDGE_MIN, EDGE_MAX, _byte(bits, 4))))
		fade *= strong * _streaks[j + 4]
		if sweeping:
			var reached := front + (_streaks[j + 5] - 0.5) * FRONT_BAND
			if along > reached:
				continue
			var wave := clampf(1.0 - (reached - along) / FRONT_BAND, 0.0, 1.0)
			fade = fade * wave if i >= active else minf(fade * (1.0 + wave), 1.0)
		var shade := int(fade * FADE_STEPS + 0.5) * 2
		if shade == 0:
			continue
		var reach := minf(_streaks[j + 3] * longer, along + POKE)
		var phase := _streaks[j + 5] * 1.5 + across * 0.02 - _clock * WAVE_SPEED
		var k := n * SEGMENTS * 2
		var previous := Vector2.ZERO
		for p in SEGMENTS + 1:
			var back := reach * SEGMENT_REACH[p]
			if p == SEGMENTS - 1:
				back = minf(3.0, reach * 0.3)
			var a := along - back
			var point := (origin + flow_dir * a + side * (across + sin(a * WAVE_K + phase) * amplitude)).floor() + pixel
			if p > 0:
				_points[k] = previous
				_points[k + 1] = point
				k += 2
			previous = point
		k = n * SEGMENTS
		for p in SEGMENTS - 1:
			_colors[k + p] = _shades[shade]
		_colors[k + SEGMENTS - 1] = _shades[shade + 1]
		n += 1
	if n > 0:
		_points.resize(n * SEGMENTS * 2)
		_colors.resize(n * SEGMENTS)
		draw_multiline_colors(_points, _colors, 1.0)


func _draw_leaves(magnitude: float, center: Vector2, extent: float, width: float) -> void:
	var side := _zone.dir.orthogonal()
	var count := floori(_leaves.size() / 4.0)
	var gust := clampf(magnitude, 0.0, 1.5)
	var half := Vector2.ONE * LEAF_SIZE * 0.5
	for i in count:
		var pace := _leaves[i * 4]
		var travel := clampf(_leaves[i * 4 + 1] * extent, MIN_TRAVEL, maxf(extent, 1.0))
		var u := _leaves[i * 4 + 2] + _drift * pace / travel
		var cycle := floori(u)
		var t := u - cycle
		var bits := _scatter(i + MAX_STREAKS, cycle)
		var along := lerpf(-POKE, maxf(extent - travel, 0.0) + POKE, _byte(bits, 0)) + t * travel
		var across := (_byte(bits, 1) + _byte(bits, 2)) * 0.5 * width
		var fade := _life(t) * _soft(minf(along, extent - along), EDGE_MAX) * _soft(minf(across, width - across), EDGE_MAX)
		if fade < 0.05:
			continue
		var wobble := _leaves[i * 4 + 3]
		var sway := sin(_sway * pace + wobble) * (2.0 + 2.0 * gust)
		var pos := center + _zone.dir * (along - extent * 0.5) + side * (across - width * 0.5 + sway)
		pos.y += sin(_clock * 0.9 + wobble * 2.0) * 2.0 * (1.0 - minf(gust, 1.0))
		var frame := posmod(floori(_spin * pace + wobble), LEAF_FRAMES)
		draw_texture_rect_region(_leaf, Rect2((pos - half).round(), half * 2.0), Rect2(frame * LEAF_SIZE, 0.0, LEAF_SIZE, LEAF_SIZE), Color(1.0, 1.0, 1.0, fade * (0.6 + 0.4 * minf(gust, 1.0))))
