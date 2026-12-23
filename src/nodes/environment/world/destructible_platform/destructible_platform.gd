class_name DestructiblePlatform
extends Area2D

enum State { INTACT, WARNING, COLLAPSING }

@export_range(1, 100) var platform_length: int = 1
@export_range(0.1, 100.0) var destruction_time: float = 1.5
@export_range(0.1, 100.0) var tile_fall_delay: float = 0.15
@export_range(1, 10000) var fall_distance: float = 150.0
@export_range(0.1, 100.0) var fall_duration: float = 0.5
@export_range(0.0, 100.0) var fade_duration: float = 0.3
@export_range(0.0, 100.0) var initial_shake_intensity: float = 2.0
@export_range(1.0, 100.0) var max_shake_intensity: float = 10.0
@export var warning_particles_color: Color = Color(0.9, 0.6, 0.3, 1.0)
@export var destruction_particles_color: Color = Color(0.7, 0.7, 0.7, 1.0)

var _state: State = State.INTACT
var _from_left: bool = true
var _ticks: int = 0
var _warn_ticks: int = 1
var _delay_ticks: int = 1
var _dropped: int = 0
var _warning_particles: CPUParticles2D = null
# own dice, drawn per frame the shared ones would run ahead on a fast display
var _shake_rng := RandomNumberGenerator.new()

@onready var _base: TileMapLayer = $base


func _init() -> void:
	add_to_group(LevelManager.STORABLE)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	TilePlatformBuilder.build(_base, platform_length)
	MapKit.dress_fill(_base)
	$CollisionShape2D.scale.x = platform_length
	$CollisionShape2D.position = Vector2(platform_length * 8, -5.0)
	var tps := Engine.physics_ticks_per_second
	_warn_ticks = maxi(1, roundi(destruction_time * tps))
	_delay_ticks = maxi(1, roundi(tile_fall_delay * tps))
	body_entered.connect(_on_body_entered)
	process_physics_priority = -1


func is_crumbling() -> bool:
	return _state != State.INTACT


func _physics_process(_delta: float) -> void:
	_base.position = Vector2.ZERO
	_base.force_update_transform()
	if _state == State.INTACT:
		return
	_ticks += 1
	if _state == State.WARNING:
		if _ticks > _warn_ticks:
			_start_collapse()
	else:
		_drop_due_tiles()


func _process(_delta: float) -> void:
	if _state == State.INTACT:
		return
	var shake := lerpf(initial_shake_intensity, max_shake_intensity, float(_dropped) / platform_length)
	_base.position = Vector2(_shake_rng.randf_range(-shake, shake), _shake_rng.randf_range(-shake, shake))


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or _state != State.INTACT:
		return
	_state = State.WARNING
	_from_left = body.global_position.x < global_position.x + $CollisionShape2D.position.x
	_warning_particles = _particles(_tile_coords(0), warning_particles_color)
	_warning_particles.amount = 30
	_warning_particles.lifetime = 1.0
	_warning_particles.explosiveness = 0.1
	_warning_particles.gravity = Vector2(0, 40)
	_warning_particles.initial_velocity_min = 30
	_warning_particles.initial_velocity_max = 50
	add_child(_warning_particles)


func _start_collapse() -> void:
	_state = State.COLLAPSING
	_ticks = 0
	_warning_particles.queue_free()


func _drop_due_tiles() -> void:
	while _dropped < platform_length and _ticks > _dropped * _delay_ticks:
		_drop_tile(_dropped)
		_dropped += 1
	if _dropped == platform_length:
		queue_free()


func _tile_coords(order: int) -> Vector2i:
	return Vector2i(order if _from_left else platform_length - 1 - order, 0)


func _drop_tile(order: int) -> void:
	var coords := _tile_coords(order)
	var burst := _particles(coords, destruction_particles_color)
	burst.amount = 20
	burst.lifetime = 0.7
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.spread = 90
	burst.gravity = Vector2(0, 100)
	burst.initial_velocity_min = 50
	burst.initial_velocity_max = 70
	burst.finished.connect(burst.queue_free)
	get_parent().add_child(burst)
	burst.global_position = _base.to_global(_base.map_to_local(coords))
	var source := _base.tile_set.get_source(TilePlatformBuilder.TILE_SOURCE_ID) as TileSetAtlasSource
	var tile_size := Vector2(source.texture_region_size)
	var sprite := Sprite2D.new()
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sprite.texture = source.texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(TilePlatformBuilder.atlas_coords(coords.x, platform_length)) * tile_size, tile_size)
	sprite.centered = false
	sprite.material = _base.material
	sprite.add_to_group(LevelManager.DEBRIS)
	_base.set_cell(coords, -1)
	get_parent().add_child(sprite)
	sprite.global_position = _base.to_global(_base.map_to_local(coords)) - tile_size * 0.5
	_animate_fall(sprite)


func _animate_fall(sprite: Sprite2D) -> void:
	var fade := minf(fade_duration, fall_duration)
	var tween := sprite.create_tween().set_parallel(true)
	tween.tween_property(sprite, "position:y", sprite.position.y + fall_distance, fall_duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(sprite, "rotation", (1 if randf() > 0.5 else -1) * PI / 4, fall_duration).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "modulate:a", 0.0, fade).set_delay(fall_duration - fade)
	tween.tween_callback(sprite.queue_free).set_delay(fall_duration)


func _particles(coords: Vector2i, color: Color) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.randomness = 0.5
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(8, 2)
	particles.direction = Vector2(0, -1)
	particles.color = color
	particles.position = _base.map_to_local(coords)
	particles.add_to_group(LevelManager.DEBRIS)
	return particles
