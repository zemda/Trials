class_name SwitchPlate
extends Node2D

signal changed(on: bool)

const HOUSING: Texture2D = preload("res://assets/sprites/switch/plate_housing.svg")
const BUTTON: Texture2D = preload("res://assets/sprites/switch/plate_button.svg")
const BUTTON_DOWN: Texture2D = preload("res://assets/sprites/switch/plate_button_down.svg")
const BUTTON_HEAVY: Texture2D = preload("res://assets/sprites/switch/plate_button_heavy.svg")
const SENSOR := Vector2(12.0, 5.0)
const SENSOR_OFFSET := Vector2(0.0, -1.5)
const PRESSERS: StringName = &"plate_pressers"

## Comma separated
@export var channel: String = ""
@export var by_player: bool = true
@export var by_enemies: bool = true
## Physics layer bits that also press it
@export var extra_mask: int = 0
## Stays pressed after the weight leaves
@export var latch: bool = false
## Only a slam presses it, standing on it keeps it down
@export var heavy: bool = false
## Seconds the plate stays pressed after the weight leaves
@export_range(0.0, 5.0) var linger: float = 0.0
## Colour and glyph index, -1 derives them from the channel
@export var symbol: int = -1
@export var cable: bool = true

var _slammed: bool = false
var _linger_ticks: int = 0
var _shape := RectangleShape2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _button: Sprite2D
var _glyph: Sprite2D
var _trigger: SwitchTrigger

@onready var _dress: KitDress = $KitDress


func _init() -> void:
	process_physics_priority = -10
	add_to_group("switch_triggers")
	_shape.size = SENSOR
	_query.shape = _shape
	_query.collide_with_areas = false


func _enter_tree() -> void:
	SwitchLink.bump()


func _exit_tree() -> void:
	if _trigger != null:
		_trigger.unbind()
	else:
		SwitchLink.bump()


func _ready() -> void:
	var housing := Sprite2D.new()
	housing.texture = _dress.texture(HOUSING)
	housing.centered = false
	housing.position = Vector2(-8, 0)
	housing.z_index = 1
	add_child(housing)
	_button = Sprite2D.new()
	_button.centered = false
	add_child(_button)
	_glyph = Sprite2D.new()
	_glyph.centered = false
	_glyph.position = Vector2(-3, 2)
	_glyph.z_index = 1
	add_child(_glyph)
	_trigger = SwitchTrigger.new(self, _paint, restore, changed.emit)
	_trigger.bind(_glyph)


func _physics_process(_delta: float) -> void:
	if _trigger.is_player_dead():
		return
	_trigger.refresh_look()
	var pressed := _is_pressed()
	if heavy:
		_slammed = _slammed and pressed
		pressed = _slammed
	if linger > 0.0:
		_linger_ticks = roundi(linger * Engine.physics_ticks_per_second) if pressed else maxi(_linger_ticks - 1, 0)
		pressed = pressed or _linger_ticks > 0
	if latch:
		pressed = pressed or _trigger.on
	if pressed != _trigger.on:
		_trigger.set_on(pressed)
	_trigger.refresh_cables(cable)


func is_on() -> bool:
	return _trigger.on if _trigger != null else false


func snapshot_on() -> bool:
	return _trigger.snap if _trigger != null else false


func take_snapshot() -> void:
	_trigger.take_snapshot(latch)


func heavy_press() -> void:
	_slammed = true


func restore() -> void:
	_slammed = false
	_linger_ticks = 0
	if _trigger.on != _trigger.snap:
		_trigger.set_on(_trigger.snap)


func glyph_texture() -> Texture2D:
	return _glyph.texture


func glyph_modulate() -> Color:
	return _glyph.modulate


func button_texture() -> Texture2D:
	return _button.texture


func cable_start() -> Vector2:
	return global_position + Vector2(0, 8)


func _is_pressed() -> bool:
	var mask := extra_mask
	if by_player and _trigger.has_player():
		mask |= 2
	if by_enemies:
		mask |= 8
	var spot := Transform2D(0.0, global_position + SENSOR_OFFSET)
	if _is_pressed_by_presser(Rect2(spot.origin - SENSOR / 2.0, SENSOR)):
		return true
	if mask == 0:
		return false
	_query.collision_mask = mask
	_query.transform = spot
	return not get_world_2d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _is_pressed_by_presser(sensor: Rect2) -> bool:
	if not by_player:
		return false
	for node in get_tree().get_nodes_in_group(PRESSERS):
		if sensor.intersects(node.press_rect()):
			return true
	return false


func _paint() -> void:
	_trigger.paint_glyph()
	_button.texture = BUTTON_DOWN if _trigger.on else (BUTTON_HEAVY if heavy else BUTTON)
	_button.position = Vector2(-6, -1 if _trigger.on else -4)
