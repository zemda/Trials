extends Area2D
class_name HookPoint

## it will tear under him
signal frayed

enum Aim { NONE, LOCKED, UNREACHABLE }

const MODULE_WIDTH := 14
const CAP_WIDTH := 3
const FRAGILE_RAIL := preload("res://assets/sprites/world/hook_point/hook_point_rail_fragile.svg")
const FRAGILE_CAP := preload("res://assets/sprites/world/hook_point/hook_point_cap_fragile.svg")
const BREAK_EFFECT := preload("res://nodes/environment/world/hook_point/hook_point_break.gd")
const MOUNT_OVERHANG := 2
const LOCK_TOP := 4.0
const FLASH_TIME := 0.22
const JOLT_TIME := 0.12
const SHIVER_RATE := 16.0

## how likely it breaks each time it is let go, 0 never does
@export_range(0.0, 1.0) var one_time_use_chance: float = 0.0
## s a marked one holds him before it tears under him, 0 only when he lets go
@export var tears_after := 0.0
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
const CHAIN_MOUNT := preload("res://nodes/environment/shared/master_chain/mount/ChainMount.tscn")

var _width := MODULE_WIDTH
var _height := 0
var _aim := Aim.NONE
var _spot_x := 0.0
var _flash := 0.0
var _jolt := 0.0
var _shiver_time := 0.0
var _held_for := 0.0

@onready var _art: Node2D = $Art
@onready var _rail: Sprite2D = $Art/Rail
@onready var _left_cap: Sprite2D = $Art/LeftCap
@onready var _right_cap: Sprite2D = $Art/RightCap
@onready var _reticle: AimLockReticle = $Art/Lock
@onready var _glint: Sprite2D = $Art/Glint
@onready var _fragile_rail_dress: KitDress = $FragileRailDress
@onready var _fragile_cap_dress: KitDress = $FragileCapDress
@onready var _mount_dress: KitDress = $MountDress


func _init() -> void:
	add_to_group(GrapplingHook.HOOKABLE)


func _ready() -> void:
	if is_fragile():
		add_to_group(LevelManager.STORABLE)
		_add_replay_track()
	_reticle.layout = _place_lock
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	scale.x = x_scale
	_build_art()
	_update_shader_parameters()
	set_process(false)
	set_physics_process(false)


func _add_replay_track() -> void:
	var track := ReplayTrack.new()
	track.always = true
	add_child(track)


func is_fragile() -> bool:
	return one_time_use_chance > 0.0


func set_aim(state: Aim, world_spot := Vector2.ZERO) -> void:
	var spot := clampf(_art.to_local(world_spot).x, 0.0, _width) if state == Aim.LOCKED else _spot_x
	if state == _aim and spot == _spot_x:
		return
	_spot_x = spot
	_aim = state
	_reticle.set_aim(state)
	set_process(true)


func _build_art() -> void:
	_width = MODULE_WIDTH * x_scale
	_art.scale.x = 1.0 / x_scale
	if is_fragile():
		_rail.texture = _fragile_rail_dress.texture(FRAGILE_RAIL)
		_left_cap.texture = _fragile_cap_dress.texture(FRAGILE_CAP)
		_right_cap.texture = _left_cap.texture
	_height = _rail.texture.get_height()
	_rail.region_rect = Rect2(0, 0, _width, _height)
	_right_cap.offset.x = _width - CAP_WIDTH
	_shader_material = _rail.material
	_mount()


func _set_glow(parameter: String, value: Variant) -> void:
	if _shader_material:
		_shader_material.set_shader_parameter(parameter, value)


func _mount() -> void:
	if is_fragile() or not _mount_dress.has_art() or _is_carried():
		return
	var mount_texture := _mount_dress.texture(null)
	var parts: Array[Sprite2D] = [_rail, _left_cap, _right_cap]
	for x in [-MOUNT_OVERHANG, _width - mount_texture.get_width() + MOUNT_OVERHANG]:
		var mount := Sprite2D.new()
		mount.texture = mount_texture
		mount.centered = false
		mount.position.x = x
		mount.show_behind_parent = true
		_art.add_child(mount)
		parts.append(mount)
	_mount_dress.plate(parts)
	_hang_from_block()


func _hang_from_block() -> void:
	var hanger := CHAIN_MOUNT.instantiate() as ChainMount
	hanger.holder_only = true
	hanger.position = Vector2(_width * 0.5, 0.0)
	_art.add_child(hanger)


func _is_carried() -> bool:
	var node := get_parent()
	while node != null:
		if node is PhysicsBody2D:
			return true
		node = node.get_parent()
	return false


func _update_shader_parameters() -> void:
	if _shader_material:
		var params: Dictionary = {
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
	var side := AimLockReticle.SIZE + gap
	var bottom := _height + gap + 2.0 - AimLockReticle.SIZE
	var corners := _reticle.get_children()
	corners[0].position = Vector2(-side, LOCK_TOP)
	corners[1].position = Vector2(_width + gap, LOCK_TOP)
	corners[2].position = Vector2(-side, bottom)
	corners[3].position = Vector2(_width + gap, bottom)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	_jolt = maxf(_jolt - delta / JOLT_TIME, 0.0)
	var held := _current_anchor != null
	var locked := _aim == Aim.LOCKED and not held
	_reticle.advance(delta, held)
	_glint.visible = locked
	if locked:
		_glint.position = Vector2(roundf(_spot_x) - 3.0, _height + 1.0)
	_set_glow("highlight", _reticle.progress() if locked else (1.0 if held else 0.0))
	_set_glow("spot_x", _spot_x if locked else -100.0)
	_set_glow("flash", _flash)

	var offset := Vector2(0.0, -roundf(_jolt))
	var shivering := _marked_for_removal and held
	if shivering:
		_shiver_time += delta
		offset.y += 1.0 if fmod(_shiver_time * SHIVER_RATE, 1.0) < 0.5 and fmod(_shiver_time, 0.5) < 0.2 else 0.0
	_art.position = Vector2(1, 0) + offset

	if not (shivering or _flash > 0.0 or _jolt > 0.0 or not _reticle.is_settled()):
		set_process(false)


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group(GrappleAnchor.GROUP):
		_handle_anchor_entered(area)


func _handle_anchor_entered(anchor: Area2D) -> void:
	_current_anchor = anchor
	_flash = 1.0
	_jolt = 1.0
	set_process(true)

	_marked_for_removal = is_fragile() and randf() < one_time_use_chance
	if _marked_for_removal:
		_shiver_time = 0.0
		_set_glow("warning", 1.0)
		_held_for = 0.0
		set_physics_process(tears_after > 0.0)
		if tears_after > 0.0:
			frayed.emit()


func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group(GrappleAnchor.GROUP) and area == _current_anchor:
		_handle_anchor_exited()


func _handle_anchor_exited() -> void:
	_current_anchor = null
	set_physics_process(false)
	if _marked_for_removal:
		_break()
	else:
		set_process(true)


func _physics_process(delta: float) -> void:
	_held_for += delta
	if _held_for >= tears_after:
		# letting go is what breaks it
		set_physics_process(false)
		GameManager.get_player().hook.let_go()


# stays in the tree, a replay draws its copy from it
func _break() -> void:
	_create_break_effect()
	hide()
	remove_from_group(GrapplingHook.HOOKABLE)
	collision_layer = 0
	set_deferred("monitoring", false)


func _create_break_effect() -> void:
	var level := get_tree().current_scene
	if level == null:
		return
	var effect: Node2D = BREAK_EFFECT.new()
	level.add_child(effect)
	effect.global_transform = _art.global_transform.orthonormalized()
	effect.setup(_rail.texture, _left_cap.texture, _width, _shader_material.duplicate())
