class_name Background
extends ColorRect

const PLAIN_SKY: BackgroundTheme = preload("res://levels/background/themes/sky.tres")
const PLAIN_CAVE_PATH := "res://levels/background/themes/cave.tres"
const FIRST_LOOK := WallPainter.SHADER

static var _sky_clock: float = 0.0
static var _sky_clock_frame: int = -1

@export_group("Material Settings")
## Both looks use the same shader, they differ in the Milky Way
@export_enum("v1", "v2") var shader_choice: int = 0:
	set(value):
		shader_choice = value
		_override(&"milkyway_style", value)

@export_group("Background Settings")
## How far away the sky is: 0 moves with the level, 1 stays on the screen
@export_range(0.0, 1.0) var bg_parallax_strength: float = 0.85:
	set(value):
		bg_parallax_strength = value
		_override(&"parallax_strength", value)

@export var bg_time_scale: float = 0.3:
	set(value):
		bg_time_scale = value
		_override(&"time_scale", value)

@export_range(1.0, 5000.0) var scale_factor: float = 600.0:
	set(value):
		scale_factor = value
		_override(&"scale_factor", value)

## Arrangement of the aurora, the Milky Way and the shooting stars, negative derives it from the level
@export var sky_seed: float = -1.0:
	set(value):
		sky_seed = value
		if _painters != null:
			_painters.sky_material.set_shader_parameter(&"sky_seed", _resolved_seed())

@export_group("Star Settings")
@export_range(0.0, 1.0) var star_density: float = 0.03:
	set(value):
		star_density = value
		_override(&"star_density", value)

@export_range(0.0, 5.0) var star_twinkle_speed: float = 3.675:
	set(value):
		star_twinkle_speed = value
		_override(&"star_twinkle_speed", value)

@export var star_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		star_color = value
		_override(&"star_color", value)

@export_group("Aurora Settings")
@export var aurora_enabled: bool = false:
	set(value):
		aurora_enabled = value
		_override(&"aurora_intensity", aurora_intensity if aurora_enabled else 0.0)

@export_range(0.0, 1.0) var aurora_intensity: float = 0.288:
	set(value):
		aurora_intensity = value
		_override(&"aurora_intensity", aurora_intensity if aurora_enabled else 0.0)

@export_range(0.0, 5.0) var aurora_speed: float = 2.0:
	set(value):
		aurora_speed = value
		_override(&"aurora_speed", value)

@export var aurora_color1: Color = Color(0.1, 0.5, 0.8, 1.0):
	set(value):
		aurora_color1 = value
		_override(&"aurora_color1", value)

@export var aurora_color2: Color = Color(0.1, 0.8, 0.4, 1.0):
	set(value):
		aurora_color2 = value
		_override(&"aurora_color2", value)

@export_range(0.0, 3.0) var aurora_frequency: float = 0.379:
	set(value):
		aurora_frequency = value
		_override(&"aurora_frequency", value)

@export_group("Milky Way Settings")
@export var milkyway_enabled: bool = true:
	set(value):
		milkyway_enabled = value
		_override(&"milkyway_intensity", milkyway_intensity if milkyway_enabled else 0.0)

@export_range(0.0, 2.0) var milkyway_intensity: float = 1.0:
	set(value):
		milkyway_intensity = value
		_override(&"milkyway_intensity", milkyway_intensity if milkyway_enabled else 0.0)

## Larger values give a narrower band
@export_range(0.1, 10.0) var milkyway_scale_factor: float = 1.0:
	set(value):
		milkyway_scale_factor = value
		_override(&"milkyway_scale_factor", value)

@export var milkyway_color: Color = Color(0.5, 0.5, 0.8, 0.2):
	set(value):
		milkyway_color = value
		_override(&"milkyway_color", value)

@export_group("Shooting Star Settings")
@export var shooting_stars_enabled: bool = true:
	set(value):
		shooting_stars_enabled = value
		_override(&"shooting_star_chance", shooting_star_chance if shooting_stars_enabled else 0.0)

@export_range(0.0, 1.0) var shooting_star_chance: float = 1.0:
	set(value):
		shooting_star_chance = value
		_override(&"shooting_star_chance", shooting_star_chance if shooting_stars_enabled else 0.0)

@export_range(0.5, 10.0) var shooting_star_speed: float = 1.31:
	set(value):
		shooting_star_speed = value
		_override(&"shooting_star_speed", value)

@export_group("Scenery")
## theme behind the level outside the zones, the sky settings above only touch skies
@export var map_theme: BackgroundTheme = PLAIN_SKY:
	set(value):
		map_theme = value
		_update_scenery()

## theme inside the zones, empty is the plain cave, walls can open onto a sky but two skies do not mix
@export var zone_theme: BackgroundTheme:
	set(value):
		zone_theme = value
		_update_scenery()

## The zone covers everything below this height in world pixels, INF leaves it out
@export var zone_below: float = INF:
	set(value):
		zone_below = value
		_update_scenery()

## Another zone as a world rectangle, an empty one is left out
@export var zone_rect: Rect2 = Rect2():
	set(value):
		zone_rect = value
		_update_scenery()

## world rectangles the walls stay inside, so their edges hide under tiles, empty leaves them free
@export var zone_bounds: Array[Rect2] = []:
	set(value):
		zone_bounds = value
		_update_scenery()

## camera height the sky and its layers are laid out around, set it to where the level is played
@export var backdrop_height: float = 0.0:
	set(value):
		backdrop_height = value
		_update_scenery()

## Shifts the rock patterns sideways, negative derives it from the level
@export var scenery_seed: float = -1.0:
	set(value):
		scenery_seed = value
		_update_scenery()

@onready var _home := position

var _painters: BackgroundPainters
var _covered := 0.0
var _sky_overrides: Dictionary[StringName, Variant] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	_painters = BackgroundPainters.new(self)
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


func cover(more: float) -> void:
	_covered += more
	visible = _covered < 0.999


func has_scenery() -> bool:
	return _painters != null and _painters.has_walls()


func hang(picture: Transform2D) -> void:
	position = picture * _home
	scale.y = picture.y.y
	reset_physics_interpolation()
	_painters.hang(picture)


func zones() -> Array[Rect2]:
	var list: Array[Rect2] = []
	if is_finite(zone_below):
		list.append(Rect2(-ViewQuad.FAR_AWAY, zone_below, 2.0 * ViewQuad.FAR_AWAY, ViewQuad.FAR_AWAY))
	if zone_rect.has_area():
		list.append(zone_rect)
	return list


## the plain cave is only loaded for a map that has zones and names no theme
func inside_theme() -> BackgroundTheme:
	if zone_theme != null or zones().is_empty():
		return zone_theme
	return load(PLAIN_CAVE_PATH) as BackgroundTheme


func bounded_zones() -> Array[Rect2]:
	if zone_bounds.is_empty():
		return ZoneArea.merged(zones())
	var list: Array[Rect2] = []
	for zone in zones():
		for bound in zone_bounds:
			var part := zone.intersection(bound)
			if part.has_area():
				list.append(part)
	return ZoneArea.merged(list)


func _push_view() -> void:
	if not is_inside_tree() or _painters == null:
		return
	var camera := get_viewport().get_camera_2d()
	_painters.show(camera.get_screen_center_position() if camera != null else Vector2.ZERO, _sky_clock)


func _update_scenery() -> void:
	if not is_node_ready():
		return
	var outside := map_theme
	var inside := inside_theme()
	if inside == null:
		inside = outside
	var list := zones() if inside != outside else ([] as Array[Rect2])
	var outer: BackgroundTheme = outside if outside.draws_walls() else null
	var inner: BackgroundTheme = inside if inside.draws_walls() and not list.is_empty() else null
	var sky := outside
	if outer != null:
		sky = inside if inner == null and not list.is_empty() else PLAIN_SKY
	elif inner == null and not list.is_empty():
		push_warning("two skies do not mix, %s is left out" % inside.resource_path.get_file())
	_painters.use_sky(sky, _sky_overrides, _resolved_seed())
	_painters.use_height(backdrop_height)
	_painters.use_walls(outer, inner, list, zone_bounds, fmod(_resolved_scenery_seed() * 613.0, 4096.0))
	_painters.use_tint(outside.light_tint, inside.light_tint if not list.is_empty() else outside.light_tint, bounded_zones())


func _override(param: StringName, value: Variant) -> void:
	_sky_overrides[param] = value
	if _painters != null:
		_painters.sky_material.set_shader_parameter(param, value)


func _resolved_scenery_seed() -> float:
	return scenery_seed if scenery_seed >= 0.0 else _resolved_seed()


func _resolved_seed() -> float:
	if sky_seed >= 0.0:
		return sky_seed
	var level_path := owner.scene_file_path if owner != null else scene_file_path
	return float(level_path.hash() % 997) * 0.05
