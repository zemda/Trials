extends Area2D
class_name HookPoint

enum Aim { NONE, LOCKED, UNREACHABLE }

const MODULE_WIDTH := 14
const CAP_WIDTH := 3
const FRAGILE_RAIL := preload("res://assets/sprites/world/hook_point/hook_point_rail_fragile.svg")
const FRAGILE_CAP := preload("res://assets/sprites/world/hook_point/hook_point_cap_fragile.svg")
const BREAK_EFFECT := preload("res://nodes/environment/world/hook_point/hook_point_break.gd")
const LOCK_COLOR := Color(0.75, 0.88, 1.0)
const UNREACHABLE_COLOR := Color(0.6, 0.6, 0.68, 0.55)
const LOCK_TIME := 0.14
const LOCK_GAP := 1.0
const LOCK_SIZE := 4.0
const LOCK_TOP := 4.0
const LOCK_SWING := 3.0
const FLASH_TIME := 0.22
const JOLT_TIME := 0.12
const SHIVER_RATE := 16.0

@export_range(0.0, 1.0) var one_time_use_chance: float = 0.5
@export var is_one_time_use: bool = true
@export_range(1, 100) var x_scale: int = 1

@export_category("Visual Settings")
@export_range(1.0, 10.0) var line_height: float = 8.0:
	set(value):
		line_height = value
		_set_glow("line_height", value)
@export var base_color: Color = Color(0.4, 0.7, 1.0, 1.0):
	set(value):
		base_color = value
		_set_glow("base_color", value)
@export var glow_color: Color = Color(0.6, 0.9, 1.0, 0.8):
	set(value):
		glow_color = value
		_set_glow("glow_color", value)
@export_range(0.5, 5.0) var glow_intensity: float = 0.5:
	set(value):
		glow_intensity = value
		_set_glow("glow_intensity", value)
@export_range(0.01, 0.3) var glow_width: float = 0.3:
	set(value):
		glow_width = value
		_set_glow("glow_width", value)
@export_range(0.1, 5.0) var pulse_speed: float = 1.5:
	set(value):
		pulse_speed = value
		_set_glow("pulse_speed", value)
@export_range(0.1, 5.0) var shimmer_speed: float = 0.5:
	set(value):
		shimmer_speed = value
		_set_glow("shimmer_speed", value)

var _current_anchor: Area2D = null
var _marked_for_removal: bool = false
var _shader_material: ShaderMaterial = null
var _width := MODULE_WIDTH
var _height := 0
var _aim := Aim.NONE
var _aim_time := 0.0
var _spot_x := 0.0
var _flash := 0.0
var _jolt := 0.0
var _shiver_time := 0.0

@onready var _art: Node2D = $Art
@onready var _rail: Sprite2D = $Art/Rail
@onready var _left_cap: Sprite2D = $Art/LeftCap
@onready var _right_cap: Sprite2D = $Art/RightCap
@onready var _lock: Node2D = $Art/Lock
@onready var _glint: Sprite2D = $Art/Glint


func _init() -> void:
	add_to_group("Hookable")
	if is_one_time_use:
		add_to_group("storable")


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	scale.x = x_scale
	_build_art()
	_update_shader_parameters()
	set_process(false)


## True when this point may break after a hook lets go of it.
func is_fragile() -> bool:
	return is_one_time_use and one_time_use_chance > 0.0


func art_width() -> int:
	return _width


func get_aim() -> Aim:
	return _aim


func set_aim(state: Aim, world_spot := Vector2.ZERO) -> void:
	if state == Aim.LOCKED:
		_spot_x = clampf(_art.to_local(world_spot).x, 0.0, _width)
	if state == _aim:
		return
	_aim = state
	_aim_time = 0.0
	set_process(true)


func _build_art() -> void:
	_width = MODULE_WIDTH * x_scale
	_art.scale.x = 1.0 / x_scale
	if is_fragile():
		_rail.texture = FRAGILE_RAIL
		_left_cap.texture = FRAGILE_CAP
		_right_cap.texture = FRAGILE_CAP
	_height = _rail.texture.get_height()
	_rail.region_rect = Rect2(0, 0, _width, _height)
	_right_cap.offset.x = _width - CAP_WIDTH
	_shader_material = _rail.material
	_place_lock(LOCK_GAP)


func _set_glow(parameter: String, value: Variant) -> void:
	if _shader_material:
		_shader_material.set_shader_parameter(parameter, value)


func _update_shader_parameters() -> void:
	if _shader_material:
		var params = {
			"base_color": base_color,
			"glow_color": glow_color,
			"line_height": line_height,
			"glow_intensity": glow_intensity,
			"glow_width": glow_width,
			"pulse_speed": pulse_speed,
			"shimmer_speed": shimmer_speed,
			"fragile": 1.0 if is_fragile() else 0.0,
		}

		for param in params:
			_shader_material.set_shader_parameter(param, params[param])


func _place_lock(gap: float) -> void:
	var side := LOCK_SIZE + gap
	var bottom := _height + gap + 2.0 - LOCK_SIZE
	var corners := _lock.get_children()
	corners[0].position = Vector2(-side, LOCK_TOP)
	corners[1].position = Vector2(_width + gap, LOCK_TOP)
	corners[2].position = Vector2(-side, bottom)
	corners[3].position = Vector2(_width + gap, bottom)


func _process(delta: float) -> void:
	_aim_time += delta
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	_jolt = maxf(_jolt - delta / JOLT_TIME, 0.0)

	var locked := _aim == Aim.LOCKED and _current_anchor == null
	var shown := _aim != Aim.NONE and _current_anchor == null
	_lock.visible = shown
	_glint.visible = locked
	if shown:
		var settle := clampf(_aim_time / LOCK_TIME, 0.0, 1.0)
		var swing := LOCK_SWING * (1.0 - settle) * (1.0 - settle) if locked else 1.0
		_place_lock(roundf(LOCK_GAP + swing))
		_lock.modulate = LOCK_COLOR if locked else UNREACHABLE_COLOR
		_glint.position = Vector2(roundf(_spot_x) - 3.0, _height + 1.0)
	_set_glow("highlight", minf(_aim_time / LOCK_TIME, 1.0) if locked else (1.0 if _current_anchor != null else 0.0))
	_set_glow("spot_x", _spot_x if locked else -100.0)
	_set_glow("flash", _flash)

	var offset := Vector2(0.0, -roundf(_jolt))
	if _marked_for_removal and _current_anchor != null:
		_shiver_time += delta
		offset.y += 1.0 if fmod(_shiver_time * SHIVER_RATE, 1.0) < 0.5 and fmod(_shiver_time, 0.5) < 0.2 else 0.0
	_art.position = Vector2(1, 0) + offset

	var animating := _flash > 0.0 or _jolt > 0.0 or _aim_time < LOCK_TIME
	if not animating and _aim == Aim.NONE and _current_anchor == null:
		set_process(false)


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("grapple_anchor"):
		_handle_anchor_entered(area)


func _handle_anchor_entered(anchor: Node2D) -> void:
	_current_anchor = anchor
	_flash = 1.0
	_jolt = 1.0
	set_process(true)

	if is_one_time_use:
		_marked_for_removal = randf() < one_time_use_chance
		if _marked_for_removal:
			_shiver_time = 0.0
			_set_glow("warning", 1.0)


func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group("grapple_anchor") and area == _current_anchor:
		_handle_anchor_exited()


func _handle_anchor_exited() -> void:
	if _marked_for_removal:
		_create_break_effect()
		queue_free()
	else:
		_set_glow("warning", 0.0)

	_current_anchor = null
	_marked_for_removal = false


func _create_break_effect() -> void:
	var level := get_tree().current_scene
	if level == null:
		return
	var effect: Node2D = BREAK_EFFECT.new()
	level.add_child(effect)
	effect.global_transform = _art.global_transform.orthonormalized()
	effect.setup(_rail.texture, _left_cap.texture, _width, _shader_material.duplicate())
