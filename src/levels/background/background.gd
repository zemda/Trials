extends ColorRect

const SKY_SHADER: Shader = preload("res://assets/shaders/night_sky.gdshader")
const SCENERY_SHADER: Shader = preload("res://assets/shaders/background_scenery.gdshader")
const CAVE_WALL: Texture2D = preload("res://assets/sprites/world/background/cave_wall.svg")
const CAVE_ROCK_FAR: Texture2D = preload("res://assets/sprites/world/background/cave_rock_far.svg")
const CAVE_ROCK_NEAR: Texture2D = preload("res://assets/sprites/world/background/cave_rock_near.svg")
const CAVE_MOUTH: Texture2D = preload("res://assets/sprites/world/background/cave_mouth.svg")
const SKY := 0
const CAVE := 1
const MAX_ZONES := 4
const FAR_AWAY := 1.0e6
const LAYERS: Array[Vector2] = [Vector2(0.4, 150.0), Vector2(0.55, 40.0), Vector2(0.72, -60.0)]
const VIEW_MARGIN := 32.0

static var _sky_clock: float = 0.0
static var _sky_clock_frame: int = -1
static var _mouth_rows := Vector2i(-1, -1)

@export_group("Material Settings")
## Both looks use the same shader; they differ in the Milky Way.
@export_enum("v1", "v2") var shader_choice: int = 0:
	set(value):
		shader_choice = value
		_set_param("milkyway_style", value)

@export_group("Background Settings")
## How far away the sky is: 0 moves with the level, 1 stays on the screen.
@export_range(0.0, 1.0) var bg_parallax_strength: float = 0.85:
	set(value):
		bg_parallax_strength = value
		_set_param("parallax_strength", value)

@export var bg_time_scale: float = 0.3:
	set(value):
		bg_time_scale = value
		_set_param("time_scale", value)

@export_range(1.0, 5000.0) var scale_factor: float = 600.0:
	set(value):
		scale_factor = value
		_set_param("scale_factor", value)

## Arrangement of the aurora, the Milky Way and the shooting stars; negative derives it from the level.
@export var sky_seed: float = -1.0:
	set(value):
		sky_seed = value
		_set_param("sky_seed", _resolved_seed())

@export_group("Star Settings")
@export_range(0.0, 1.0) var star_density: float = 0.03:
	set(value):
		star_density = value
		_set_param("star_density", value)

@export_range(0.0, 5.0) var star_twinkle_speed: float = 3.675:
	set(value):
		star_twinkle_speed = value
		_set_param("star_twinkle_speed", value)

@export var star_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		star_color = value
		_set_param("star_color", value)

@export_group("Aurora Settings")
@export var aurora_enabled: bool = false:
	set(value):
		aurora_enabled = value
		_set_param("aurora_intensity", _shown_aurora_intensity())

@export_range(0.0, 1.0) var aurora_intensity: float = 0.288:
	set(value):
		aurora_intensity = value
		_set_param("aurora_intensity", _shown_aurora_intensity())

## How fast the curtains wander and the rays slide.
@export_range(0.0, 5.0) var aurora_speed: float = 2.0:
	set(value):
		aurora_speed = value
		_set_param("aurora_speed", value)

## Colour of the top of the rays.
@export var aurora_color1: Color = Color(0.1, 0.5, 0.8, 1.0):
	set(value):
		aurora_color1 = value
		_set_param("aurora_color1", value)

## Colour of the bright lower edge.
@export var aurora_color2: Color = Color(0.1, 0.8, 0.4, 1.0):
	set(value):
		aurora_color2 = value
		_set_param("aurora_color2", value)

## How wavy the lower edge of the curtains is.
@export_range(0.0, 3.0) var aurora_frequency: float = 0.379:
	set(value):
		aurora_frequency = value
		_set_param("aurora_frequency", value)

@export_group("Milky Way Settings")
@export var milkyway_enabled: bool = true:
	set(value):
		milkyway_enabled = value
		_set_param("milkyway_intensity", _shown_milkyway_intensity())

@export_range(0.0, 2.0) var milkyway_intensity: float = 1.0:
	set(value):
		milkyway_intensity = value
		_set_param("milkyway_intensity", _shown_milkyway_intensity())

## Larger values give a narrower band.
@export_range(0.1, 10.0) var milkyway_scale_factor: float = 1.0:
	set(value):
		milkyway_scale_factor = value
		_set_param("milkyway_scale_factor", value)

@export var milkyway_color: Color = Color(0.5, 0.5, 0.8, 0.2):
	set(value):
		milkyway_color = value
		_set_param("milkyway_color", value)

@export_group("Shooting Star Settings")
@export var shooting_stars_enabled: bool = true:
	set(value):
		shooting_stars_enabled = value
		_set_param("shooting_star_chance", _shown_shooting_star_chance())

@export_range(0.0, 1.0) var shooting_star_chance: float = 1.0:
	set(value):
		shooting_star_chance = value
		_set_param("shooting_star_chance", _shown_shooting_star_chance())

@export_range(0.5, 10.0) var shooting_star_speed: float = 1.31:
	set(value):
		shooting_star_speed = value
		_set_param("shooting_star_speed", value)

@export_group("Scenery")
## What lies behind the level outside the zones.
@export_enum("Sky", "Cave") var scenery: int = SKY:
	set(value):
		scenery = value
		_update_scenery()

## What lies behind the level inside the zones.
@export_enum("Sky", "Cave") var zone_scenery: int = CAVE:
	set(value):
		zone_scenery = value
		_update_scenery()

## The zone covers everything below this height in world pixels; INF leaves it out.
@export var zone_below: float = INF:
	set(value):
		zone_below = value
		_update_scenery()

## Another zone as a world rectangle; an empty one is left out.
@export var zone_rect: Rect2 = Rect2():
	set(value):
		zone_rect = value
		_update_scenery()

## Shifts the rock patterns sideways; negative derives it from the level.
@export var scenery_seed: float = -1.0:
	set(value):
		scenery_seed = value
		_update_scenery()

var _own_material: ShaderMaterial
var _scenery: SceneryQuad
var _scenery_material: ShaderMaterial


class SceneryQuad extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	# The material saved in the scene is shared by every level, so each sky gets its own copy.
	_own_material = ShaderMaterial.new()
	_own_material.shader = SKY_SHADER
	material = _own_material
	_apply_all_settings()
	_update_scenery()
	_push_view()
	RenderingServer.frame_pre_draw.connect(_push_view)


func _process(delta: float) -> void:
	var frame := Engine.get_process_frames()
	if frame != _sky_clock_frame:
		_sky_clock_frame = frame
		_sky_clock += delta
	_push_view()


static func get_sky_time() -> float:
	return _sky_clock


func _push_view() -> void:
	if not is_inside_tree() or _own_material == null:
		return
	var view_center := Vector2.ZERO
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		view_center = camera.get_screen_center_position()
	var rect := get_global_rect()
	_own_material.set_shader_parameter("view_center", view_center)
	_own_material.set_shader_parameter("sky_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	_own_material.set_shader_parameter("sky_time", _sky_clock)
	if _scenery != null:
		_scenery_material.set_shader_parameter("scenery_time", _sky_clock)
		_fit_scenery()


func has_scenery() -> bool:
	return _scenery != null


func zones() -> Array[Rect2]:
	var list: Array[Rect2] = []
	if is_finite(zone_below):
		list.append(Rect2(-FAR_AWAY, zone_below, 2.0 * FAR_AWAY, FAR_AWAY))
	if zone_rect.has_area():
		list.append(zone_rect)
	return list


func _needs_scenery() -> bool:
	if scenery == CAVE:
		return true
	return zone_scenery == CAVE and not zones().is_empty()


func _update_scenery() -> void:
	if not is_node_ready():
		return
	if not _needs_scenery():
		if _scenery != null:
			_scenery.queue_free()
			_scenery = null
			_scenery_material = null
			material = _own_material
		return
	if _scenery == null:
		_scenery = SceneryQuad.new()
		_scenery.name = "Scenery"
		_scenery.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_scenery_material = ShaderMaterial.new()
		_scenery_material.shader = SCENERY_SHADER
		_scenery_material.set_shader_parameter("wall_tex", CAVE_WALL)
		_scenery_material.set_shader_parameter("far_tex", CAVE_ROCK_FAR)
		_scenery_material.set_shader_parameter("near_tex", CAVE_ROCK_NEAR)
		_scenery_material.set_shader_parameter("mouth_tex", CAVE_MOUTH)
		_scenery_material.set_shader_parameter("layers", PackedVector2Array(LAYERS))
		_scenery.material = _scenery_material
		add_child(_scenery, false, Node.INTERNAL_MODE_FRONT)
		RenderingServer.canvas_item_set_custom_rect(_scenery.get_canvas_item(), true, Rect2(-FAR_AWAY, -FAR_AWAY, 2.0 * FAR_AWAY, 2.0 * FAR_AWAY))
	var list := zones() if scenery != zone_scenery else ([] as Array[Rect2])
	var packed := PackedVector4Array()
	packed.resize(MAX_ZONES)
	for i in mini(list.size(), MAX_ZONES):
		packed[i] = Vector4(list[i].position.x, list[i].position.y, list[i].end.x, list[i].end.y)
	_scenery_material.set_shader_parameter("zones", packed)
	_scenery_material.set_shader_parameter("zone_count", mini(list.size(), MAX_ZONES))
	_scenery_material.set_shader_parameter("cave_outside", scenery == CAVE)
	_scenery_material.set_shader_parameter("pattern_shift", fmod(_resolved_scenery_seed() * 613.0, 4096.0))
	_scenery_material.set_shader_parameter("scenery_time", _sky_clock)


func _fit_scenery() -> void:
	if _mouth_rows.x < 0:
		_mouth_rows = Vector2i(CAVE_MOUTH.get_image().get_used_rect().position.y, CAVE_MOUTH.get_height())
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var full := _depth_range(view, LAYERS[0]).x >= _mouth_rows.y and get_global_rect().encloses(view.grow(VIEW_MARGIN))
	var empty := true
	for layer in LAYERS:
		empty = empty and _depth_range(view, layer).y < _mouth_rows.x
	_scenery.visible = not full and not empty
	var wanted: ShaderMaterial = _scenery_material if full else _own_material
	if material != wanted:
		material = wanted


func _depth_range(view: Rect2, layer: Vector2) -> Vector2:
	var q := Rect2(view.position + view.get_center() * (layer.x - 1.0), view.size).grow(VIEW_MARGIN)
	var low := -1.0e7
	var high := -1.0e7
	var list := zones() if scenery != zone_scenery else ([] as Array[Rect2])
	for i in mini(list.size(), MAX_ZONES):
		var z := Rect2(list[i].position * layer.x, list[i].size * layer.x)
		low = maxf(low, minf(minf(q.position.x - z.position.x, z.end.x - q.end.x), minf(q.position.y - z.position.y, z.end.y - q.end.y)))
		high = maxf(high, minf(minf(q.end.x - z.position.x, z.end.x - q.position.x), minf(q.end.y - z.position.y, z.end.y - q.position.y)))
	if scenery == CAVE:
		return Vector2(-high, -low) + Vector2.ONE * layer.y
	return Vector2(low, high) + Vector2.ONE * layer.y


func _resolved_scenery_seed() -> float:
	return scenery_seed if scenery_seed >= 0.0 else _resolved_seed()


func _apply_all_settings() -> void:
	_set_param("milkyway_style", shader_choice)
	_set_param("parallax_strength", bg_parallax_strength)
	_set_param("time_scale", bg_time_scale)
	_set_param("scale_factor", scale_factor)
	_set_param("sky_seed", _resolved_seed())
	_set_param("star_density", star_density)
	_set_param("star_twinkle_speed", star_twinkle_speed)
	_set_param("star_color", star_color)
	_set_param("aurora_intensity", _shown_aurora_intensity())
	_set_param("aurora_speed", aurora_speed)
	_set_param("aurora_color1", aurora_color1)
	_set_param("aurora_color2", aurora_color2)
	_set_param("aurora_frequency", aurora_frequency)
	_set_param("milkyway_intensity", _shown_milkyway_intensity())
	_set_param("milkyway_scale_factor", milkyway_scale_factor)
	_set_param("milkyway_color", milkyway_color)
	_set_param("shooting_star_chance", _shown_shooting_star_chance())
	_set_param("shooting_star_speed", shooting_star_speed)


func _set_param(param: StringName, value: Variant) -> void:
	var target: Material = _own_material if _own_material != null else material
	if target is ShaderMaterial:
		target.set_shader_parameter(param, value)


func _shown_aurora_intensity() -> float:
	return aurora_intensity if aurora_enabled else 0.0


func _shown_milkyway_intensity() -> float:
	return milkyway_intensity if milkyway_enabled else 0.0


func _shown_shooting_star_chance() -> float:
	return shooting_star_chance if shooting_stars_enabled else 0.0


func _resolved_seed() -> float:
	if sky_seed >= 0.0:
		return sky_seed
	var level_path := owner.scene_file_path if owner != null else scene_file_path
	return float(level_path.hash() % 997) * 0.05
