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

@export var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(160.0, 0.0)])
@export var loop: bool = false
@export_range(20.0, 600.0) var speed: float = 120.0
@export_range(0.0, 1.0) var phase: float = 0.0
@export_range(8.0, 40.0) var blade_radius: float = 14.0

var spark_bursts: int = 0

var _route: RoutePath
var _blade: Node2D
var _sprite: Sprite2D
var _shape := CircleShape2D.new()
var _probe := CircleShape2D.new()
var _sparks: CPUParticles2D
var _cap: Texture2D


func _setup() -> void:
	_cap = MapKit.texture(self, MapKit.RAIL_CAP, CAP_TEXTURE)
	_blade = $Blade
	_sprite = $Blade/Sprite2D
	_route = RoutePath.new(RoutePath.from_node(self, points), loop)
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
	return _route.total


func cycle_length() -> float:
	return _route.cycle_length()


func blade_position() -> Vector2:
	return _blade.global_position


func distance_at(ticks: float) -> float:
	return _route.distance_at(phase, speed * ticks / float(Engine.physics_ticks_per_second))


func point_at_distance(distance: float) -> Vector2:
	return _route.point_at(distance)


func lap_ticks() -> int:
	return roundi(cycle_length() / speed * float(Engine.physics_ticks_per_second))


func is_deadly_to_enemies() -> bool:
	return true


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
	var corners := _route.corners
	if corners.size() < 2:
		return
	var line := corners.duplicate()
	if loop:
		line.append(corners[0])
	draw_polyline(line, RAIL_SHADOW, 3.0)
	draw_polyline(line, RAIL_COLOR, 1.0)
	var half := _cap.get_size() / 2.0
	if loop:
		for corner in corners:
			draw_texture(_cap, corner - half)
	else:
		draw_texture(_cap, corners[0] - half)
		draw_texture(_cap, corners[corners.size() - 1] - half)
