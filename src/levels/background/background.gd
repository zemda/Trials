extends ColorRect
## The night sky behind a level.
##
## The exported values are forwarded to night_sky.gdshader. While the game runs
## the script also tells the shader where the camera is (the sky is far away, so
## it moves much less than the level) and what time it is.

const SKY_SHADER: Shader = preload("res://assets/shaders/night_sky.gdshader")

## Seconds of sky animation. Shared by every level, so the sky carries on where
## it was after a restart or a level change, and it never wraps around.
static var _sky_clock: float = 0.0
static var _sky_clock_frame: int = -1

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

## Arrangement of the aurora, the Milky Way and the shooting stars.
## Negative: derived from the level, so every level has its own sky.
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

var _own_material: ShaderMaterial


func _ready() -> void:
	# The sky keeps moving behind the pause menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Processed after the camera, which has then settled on this frame's position.
	process_priority = 1000
	# The material saved in the scene is shared by every level that uses this
	# scene, so one level's settings would leak into the next. Each sky gets its own.
	_own_material = ShaderMaterial.new()
	_own_material.shader = SKY_SHADER
	material = _own_material
	_apply_all_settings()
	_push_view()
	# Once more right before drawing, in case something moved the camera later in the frame.
	RenderingServer.frame_pre_draw.connect(_push_view)


func _process(delta: float) -> void:
	var frame := Engine.get_process_frames()
	if frame != _sky_clock_frame:
		_sky_clock_frame = frame
		_sky_clock += delta
	_push_view()


## Seconds of sky animation so far.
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
	if material is ShaderMaterial:
		material.set_shader_parameter(param, value)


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
