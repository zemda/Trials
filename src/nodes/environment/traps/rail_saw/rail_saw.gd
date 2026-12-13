class_name RailSaw
extends Trap

const CAP_TEXTURE: Texture2D = preload("res://assets/sprites/traps/rail_cap.svg")
const SPRITE_RADIUS: float = 16.0
const HIT_RATIO: float = 0.8
const SPIN_PER_TICK: float = 0.42
const SOLID_MASK: int = 1 | 1024
const SPARK_CLEARANCE: float = 3.0
const SPARK_INTERVAL: int = 5
const RAIL_COLOR: Color = Color(1.0, 1.0, 1.0, 0.38)
const RAIL_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.8)

## Corners of the rail relative to this node. A Path2D child replaces them.
@export var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(160.0, 0.0)])
## Join the last corner back to the first and keep going the same way round.
@export var loop: bool = false
## Blade speed along the rail, px/s.
@export_range(20.0, 600.0) var speed: float = 120.0
## Where on the route it starts after a respawn, 0 to 1.
@export_range(0.0, 1.0) var phase: float = 0.0
## Radius of the blade, px. The hit circle is a little smaller.
@export_range(8.0, 40.0) var blade_radius: float = 14.0

var spark_bursts: int = 0

var _route: PackedVector2Array = PackedVector2Array()
var _lengths: PackedFloat64Array = PackedFloat64Array()
var _total: float = 0.0
var _blade: Node2D
var _sprite: Sprite2D
var _shape := CircleShape2D.new()
var _probe := CircleShape2D.new()
var _sparks: CPUParticles2D


func _setup() -> void:
	_blade = $Blade
	_sprite = $Blade/Sprite2D
	_route = _collect_route()
	_measure_route()
	_shape.radius = blade_radius * HIT_RATIO
	_probe.radius = blade_radius + SPARK_CLEARANCE
	$Blade/HazardArea/CollisionShape2D.shape = _shape
	_sprite.scale = Vector2.ONE * (blade_radius / SPRITE_RADIUS)
	_sparks = _make_dust(7, 0.35, Vector2(50.0, 130.0), Vector2.UP, 80.0, Color(1.0, 0.95, 0.75, 1.0), Vector2(1.0, 1.0))
	_sparks.top_level = true
	_sparks.gravity = Vector2(0.0, 260.0)
	add_child(_sparks)
	queue_redraw()


func route_length() -> float:
	return _total


func cycle_length() -> float:
	return _total if loop else _total * 2.0


func blade_position() -> Vector2:
	return _blade.global_position


func distance_at(ticks: float) -> float:
	var cycle := cycle_length()
	if cycle <= 0.0:
		return 0.0
	var travelled := fposmod(phase * cycle + speed * ticks / float(Engine.physics_ticks_per_second), cycle)
	if not loop and travelled > _total:
		travelled = cycle - travelled
	return travelled


func point_at_distance(distance: float) -> Vector2:
	for i in _lengths.size():
		if distance <= _lengths[i] or i == _lengths.size() - 1:
			var start := _route[i]
			var end := _route[(i + 1) % _route.size()]
			var before := _lengths[i - 1] if i > 0 else 0.0
			var span := _lengths[i] - before
			return start.lerp(end, 0.0 if span <= 0.0 else clampf((distance - before) / span, 0.0, 1.0))
	return _route[0] if not _route.is_empty() else Vector2.ZERO


func lap_ticks() -> int:
	return roundi(cycle_length() / speed * float(Engine.physics_ticks_per_second))


func _collect_route() -> PackedVector2Array:
	var path := get_node_or_null("Path2D") as Path2D
	if path == null:
		for child in get_children():
			if child is Path2D:
				path = child
	if path == null or path.curve == null or path.curve.point_count < 2:
		return points
	var result := PackedVector2Array()
	for i in path.curve.point_count:
		result.append(path.transform * path.curve.get_point_position(i))
	return result


func _measure_route() -> void:
	_lengths = PackedFloat64Array()
	_total = 0.0
	var count := _route.size() if loop else _route.size() - 1
	for i in maxi(count, 0):
		_total += _route[i].distance_to(_route[(i + 1) % _route.size()])
		_lengths.append(_total)


func _step() -> void:
	if _tick % SPARK_INTERVAL == 0:
		_spark_check()


func _spark_check() -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _probe
	query.transform = Transform2D(0.0, _blade.global_position)
	query.collision_mask = SOLID_MASK
	var contacts := get_world_2d().direct_space_state.collide_shape(query, 2)
	if contacts.is_empty():
		return
	var contact: Vector2 = contacts[0]
	var away := (_blade.global_position - contact).normalized()
	_sparks.direction = away if away != Vector2.ZERO else Vector2.UP
	spark_bursts += 1
	_burst(_sparks, contact)


func _apply_pose() -> void:
	_blade.position = point_at_distance(distance_at(float(_tick)))
	_sprite.rotation = fposmod(float(_tick) * SPIN_PER_TICK, TAU)


func _reset_state() -> void:
	_blade.position = point_at_distance(distance_at(0.0))
	_blade.reset_physics_interpolation()
	spark_bursts = 0


func _draw() -> void:
	if _route.size() < 2:
		return
	var line := _route.duplicate()
	if loop:
		line.append(_route[0])
	draw_polyline(line, RAIL_SHADOW, 3.0)
	draw_polyline(line, RAIL_COLOR, 1.0)
	var half := CAP_TEXTURE.get_size() / 2.0
	if loop:
		for corner in _route:
			draw_texture(CAP_TEXTURE, corner - half)
	else:
		draw_texture(CAP_TEXTURE, _route[0] - half)
		draw_texture(CAP_TEXTURE, _route[_route.size() - 1] - half)
