class_name WindZoneVisual
extends Node2D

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

static var _shades: PackedColorArray = PackedColorArray()

var _zone: WindZone = null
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


func setup(zone: WindZone) -> void:
	_zone = zone


func _ready() -> void:
	_seed()


func _seed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(_zone.global_position.x), roundi(_zone.global_position.y))) + _zone.size.x * 31 + _zone.size.y
	var count := clampi(roundi(_zone.size.x * _zone.size.y * 0.4), 12, MAX_STREAKS)
	_streaks.resize(count * 3)
	for i in count:
		_streaks[i * 3] = rng.randf()
		_streaks[i * 3 + 1] = rng.randf()
		_streaks[i * 3 + 2] = rng.randf_range(0.7, 1.3)
	if _shades.is_empty():
		for step in FADE_STEPS + 1:
			var alpha := float(step) / FADE_STEPS
			_shades.append(Color(STREAK_COLOR, alpha * 0.3))
			_shades.append(Color(1.0, 1.0, 1.0, alpha))
	var leaves := clampi(roundi(_zone.size.x * _zone.size.y / 24.0), 2, 8)
	_leaves.resize(leaves * 4)
	for i in leaves:
		_leaves[i * 4] = 0.1 + 0.8 * (i + rng.randf_range(0.2, 0.8)) / leaves
		_leaves[i * 4 + 1] = fposmod(i * 0.618 + rng.randf() * 0.2, 1.0)
		_leaves[i * 4 + 2] = rng.randf_range(0.8, 1.2)
		_leaves[i * 4 + 3] = rng.randf() * TAU



func _process(delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not view.intersects(_zone.rect.grow(24.0)):
		return
	_look = _zone.look_at_time(Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction())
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
	_points.resize(count * 4)
	_colors.resize(count * 2)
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
		_points.resize(n * 4)
		_colors.resize(n * 2)
		draw_multiline_colors(_points, _colors, 1.0)




func _draw_leaves(magnitude: float, center: Vector2, extent: float, width: float) -> void:
	var side := _zone.dir.orthogonal()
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
		var pos := center + _zone.dir * (along - extent * 0.5) + side * ((_leaves[i * 4] - 0.5) * width + sway)
		pos.y += sin(_clock * 0.9 + wobble * 2.0) * 2.0 * (1.0 - minf(gust, 1.0))
		var frame := posmod(floori(_spin * pace + wobble), LEAF_FRAMES)
		draw_texture_rect_region(LEAF, Rect2((pos - half).round(), half * 2.0), Rect2(frame * LEAF_SIZE, 0.0, LEAF_SIZE, LEAF_SIZE), Color(1.0, 1.0, 1.0, fade * (0.6 + 0.4 * minf(gust, 1.0))))
